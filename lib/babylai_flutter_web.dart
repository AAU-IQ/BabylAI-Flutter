import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:web/web.dart' as web;

import 'babylai_flutter_platform_interface.dart';
import 'models/conversation_open_failure.dart';
import 'models/theme_config.dart';

/// Version of `@aslaluroba/help-center-react` that the plugin loads.
///
/// When you change it, also change `@aslaluroba/help-center-core` in [_widgetDeps] to the
/// core version that this version depends on.
const _widgetVersion = '3.7.0';

/// Exact versions for the widget's dependencies; without them esm.sh takes the newest version that each range allows.
const _widgetDeps =
    'react@18.3.1,react-dom@18.3.1,@aslaluroba/help-center-core@1.5.0,'
    'ably@2.30.0,i18next@26.5.11,clsx@2.1.1,tailwind-merge@3.7.0,'
    'react-markdown@10.1.0,@tabler/icons-react@3.50.0,'
    'class-variance-authority@0.7.1';

// `bundle` puts the dependencies in the widget's file. Without it the widget cannot find
// `Realtime` in the Ably module that esm.sh makes, and a chat does not start.
//
// To test a widget build that is not on npm, give the URLs of its module and stylesheet with
// `--dart-define=BABYLAI_WEB_WIDGET_URL=...` and `--dart-define=BABYLAI_WEB_STYLES_URL=...`.
// The module must import React from [_reactUrl], or the page gets two copies of React.
const _widgetUrl = String.fromEnvironment(
  'BABYLAI_WEB_WIDGET_URL',
  defaultValue:
      'https://esm.sh/@aslaluroba/help-center-react@$_widgetVersion?bundle&deps=$_widgetDeps',
);
const _stylesUrl = String.fromEnvironment(
  'BABYLAI_WEB_STYLES_URL',
  defaultValue:
      'https://esm.sh/@aslaluroba/help-center-react@$_widgetVersion/dist/index.css',
);
const _reactUrl = 'https://esm.sh/react@18.3.1';
const _reactDomUrl =
    'https://esm.sh/react-dom@18.3.1/client?deps=react@18.3.1,scheduler@0.23.2';

// The same hosts as the Android and iOS SDKs; the widget adds the slash.
const _productionBaseUrl = 'https://babylai.net/api';
const _developmentBaseUrl = 'https://babylai-be.dev.kvm.creativeadvtech.ml';

const _loadFailedCode = 'BABYLAI_NET_1002';
const _loadFailedMessage = 'The BabylAI web chat did not load';

extension type _WidgetModule(JSObject _) implements JSObject {
  @JS('HelpCenter')
  external JSAny get helpCenter;
  external void initializeHelpCenter(JSObject config);
}

extension type _React(JSObject _) implements JSObject {
  external JSObject createElement(JSAny type, JSObject props);
}

extension type _ReactDom(JSObject _) implements JSObject {
  external _Root createRoot(web.Element container);
}

extension type _Root(JSObject _) implements JSObject {
  external void render(JSObject element);
  external void unmount();
}

typedef _Modules = ({_WidgetModule widget, _React react, _ReactDom reactDom});

/// Web implementation: shows the BabylAI React widget above the Flutter view.
class BabylaiFlutterWeb extends BabylaiFlutterPlatform {
  static void registerWith(Registrar registrar) {
    BabylaiFlutterPlatform.instance = BabylaiFlutterWeb();
  }

  BabylAIHostCallbacks? _callbacks;
  Future<_Modules>? _ready;
  _Modules? _modules;
  _Root? _root;
  web.Element? _container;

  String _baseUrl = _productionBaseUrl;
  BabylAILocale _locale = BabylAILocale.english;
  JSAny? _user;
  String? _primaryColor;
  String? _screenId;
  bool _isOpen = false;
  bool _showActiveChat = false;

  /// Changes on [initialize] and [reset], so work that started before them can see that it is too late.
  int _session = 0;

  // One function object each, so React sees the same props on each render.
  late final JSFunction _getTokenJs = _getToken.toJS;
  late final JSFunction _onOpenChangeJs = _onOpenChange.toJS;
  late final JSFunction _onMessageJs = _onMessage.toJS;

  @override
  void setHostCallbacks(BabylAIHostCallbacks callbacks) {
    _callbacks = callbacks;
  }

  @override
  Future<String?> getPlatformVersion() async {
    return web.window.navigator.userAgent;
  }

  @override
  Future<void> initialize({
    required EnvironmentConfig environmentConfig,
    required BabylAILocale locale,
    Map<String, dynamic> userInfo = const {},
    ThemeConfig? themeConfig,
    bool enableHistory = false,
  }) async {
    // A chat and a token from an earlier user must not go to this one.
    _unmount();
    _clearStoredToken();

    _baseUrl = environmentConfig.isProduction
        ? _productionBaseUrl
        : _developmentBaseUrl;
    _locale = locale;
    _user = userInfo.isEmpty ? null : userInfo.jsify();
    _primaryColor = themeConfig?.primaryColorHex;

    // Load early so the first launch opens fast; a failure here shows at launch.
    _ready = null;
    _whenReady().ignore();
  }

  /// The app callbacks come through [setHostCallbacks], so there is nothing to register.
  @override
  Future<void> setTokenCallback() async {}

  @override
  Future<void> launchChat({
    required String screenId,
    required BabylAITheme theme,
  }) {
    return _show(screenId, activeChat: false);
  }

  /// Opens the active chat. If there is no active chat, the help screen shows:
  /// the web widget does not report `NoActiveChat`.
  @override
  Future<void> launchActiveChat({
    required String screenId,
    required BabylAITheme theme,
  }) {
    return _show(screenId, activeChat: true);
  }

  /// The web widget has no chat history, so it cannot open a conversation by id.
  @override
  Future<void> openConversation({
    required String conversationId,
    required BabylAITheme theme,
  }) async {
    _callbacks?.onConversationOpenFailed(
      conversationId,
      BabylAIConversationOpenFailure.historyDisabled,
    );
  }

  /// The web widget has no dark theme.
  @override
  Future<void> updateTheme(BabylAITheme theme) async {}

  @override
  Future<void> updateLocale(BabylAILocale locale) async {
    _locale = locale;
    _render();
  }

  @override
  Future<BabylAILocale> getLocale() async => _locale;

  @override
  Future<void> reset() async {
    _unmount();
    _clearStoredToken();
  }

  Future<void> _show(String screenId, {required bool activeChat}) async {
    final session = _session;
    final _Modules modules;
    try {
      modules = await _whenReady();
    } catch (error) {
      _callbacks?.onError(_loadFailedCode, _loadFailedMessage, '$error');
      throw PlatformException(
        code: _loadFailedCode,
        message: _loadFailedMessage,
        details: '$error',
      );
    }

    // The app logged out or changed the user while the widget loaded.
    if (session != _session) return;

    _modules = modules;
    _screenId = screenId;
    _showActiveChat = activeChat;
    _isOpen = true;
    _root ??= modules.reactDom.createRoot(_container ??= _addContainer());
    _render();
  }

  Future<_Modules> _whenReady() {
    return _ready ??= _load().onError<Object>((error, stackTrace) {
      // A failed load must not stay; the next call tries again.
      _ready = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  Future<_Modules> _load() async {
    final imports = [
      for (final url in [_widgetUrl, _reactUrl, _reactDomUrl])
        importModule(url.toJS).toDart,
    ];
    _addStylesheet();
    final [widget, react, reactDom] = await Future.wait(
      imports,
    ).timeout(const Duration(seconds: 30));

    final config = JSObject()
      ..['baseUrl'] = _baseUrl.toJS
      ..['getToken'] = _getTokenJs;
    (widget as _WidgetModule).initializeHelpCenter(config);

    return (
      widget: widget,
      react: react as _React,
      reactDom: reactDom as _ReactDom,
    );
  }

  void _addStylesheet() {
    const id = 'babylai-web-styles';
    if (web.document.getElementById(id) != null) return;
    final link = web.HTMLLinkElement()
      ..id = id
      ..rel = 'stylesheet'
      ..href = _stylesUrl;
    web.document.head!.append(link);
  }

  web.Element _addContainer() {
    final container = web.HTMLDivElement()..id = 'babylai-web-root';
    // Flutter sets `user-select: none` on the body; the chat text must stay selectable.
    container.style.userSelect = 'text';
    web.document.body!.append(container);
    return container;
  }

  /// Draws the widget again with the current values; the root stays, so the active chat stays.
  void _render() {
    final modules = _modules;
    final root = _root;
    if (modules == null || root == null) return;

    final props = JSObject()
      ..['helpScreenId'] = _screenId?.toJS
      ..['language'] = (_locale == BabylAILocale.arabic ? 'ar' : 'en').toJS
      // Full screen with the look of the Android and iOS SDKs, and no floating button.
      ..['appMode'] = true.toJS
      ..['open'] = _isOpen.toJS
      ..['showActiveChatOnOpen'] = _showActiveChat.toJS
      ..['onOpenChange'] = _onOpenChangeJs
      ..['onMessageReceived'] = _onMessageJs;
    // The widget's defaults apply only to a prop that is absent, not to null.
    if (_user != null) props['user'] = _user;
    if (_primaryColor case final color?) props['primaryColor'] = color.toJS;
    root.render(modules.react.createElement(modules.widget.helpCenter, props));
  }

  void _unmount() {
    _session++;
    _root?.unmount();
    _root = null;
    _container?.remove();
    _container = null;
    _isOpen = false;
  }

  /// The widget keeps the token under these keys in `sessionStorage`.
  void _clearStoredToken() {
    web.window.sessionStorage
      ..removeItem('chatbot-token')
      ..removeItem('chatbot-token-expiry');
  }

  JSPromise<JSObject> _getToken() => _tokenResponse().toJS;

  Future<JSObject> _tokenResponse() async {
    final session = _session;
    final String token;
    try {
      token = await _callbacks!.getToken();
    } catch (error) {
      _callbacks?.onError(
          'BABYLAI_AUTH_2004', 'Token refresh failed', '$error');
      rethrow;
    }
    // The widget stores the token that it gets, and this one belongs to the earlier user.
    if (session != _session) throw StateError('The BabylAI session changed');

    final response = JSObject()..['token'] = token.toJS;
    final expiresIn = _secondsUntilExpiry(token);
    if (expiresIn != null) response['expiresIn'] = expiresIn.toJS;
    return response;
  }

  /// Reads `exp` from the JWT, as the Android and iOS SDKs do; without it the widget uses its default lifetime.
  int? _secondsUntilExpiry(String token) {
    final parts = token.split('.');
    if (parts.length < 2) return null;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      final expiry = payload is Map ? payload['exp'] : null;
      if (expiry is! num) return null;
      return expiry.toInt() - DateTime.now().millisecondsSinceEpoch ~/ 1000;
    } on FormatException {
      return null;
    }
  }

  void _onOpenChange(bool isOpen) {
    _isOpen = isOpen;
    _render();
  }

  void _onMessage(JSString text) => _callbacks?.onMessageReceived(text.toDart);
}
