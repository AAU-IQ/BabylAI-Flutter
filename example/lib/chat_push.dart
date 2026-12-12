import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

const _channelId = 'babylai_chat';
const _channelName = 'Support chat';
const _notificationId = 0;
const _androidSettings = InitializationSettings(
  android: AndroidInitializationSettings('@mipmap/ic_launcher'),
);

final _notifications = FlutterLocalNotificationsPlugin();

/// A BabylAI chat push as the customer backend sends it.
class ChatPushMessage {
  const ChatPushMessage({
    required this.conversationId,
    required this.title,
    required this.body,
  });

  final String conversationId;
  final String title;
  final String body;

  /// Null for a push that is not a BabylAI chat push, so the app's other pushes pass through untouched.
  static ChatPushMessage? from(Map<String, dynamic> data) {
    final conversationId = data['conversationId'] as String? ?? '';
    if (data['babylai'] != 'true' || conversationId.isEmpty) return null;
    return ChatPushMessage(
      conversationId: conversationId,
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
    );
  }
}

/// Why the device could not be registered for chat pushes.
class ChatPushException implements Exception {
  const ChatPushException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Shows a chat push that arrives while the app is in the background or closed.
@pragma('vm:entry-point')
Future<void> showChatPushInBackground(RemoteMessage message) async {
  final push = ChatPushMessage.from(message.data);
  if (push == null || defaultTargetPlatform != TargetPlatform.android) return;
  // A background isolate starts with no plugin state, so the notifications plugin is set up again here.
  await _notifications.initialize(settings: _androidSettings);
  await _showOnAndroid(push);
}

// The customer backend sends Android pushes as data only, so the app builds the notification in every app state.
Future<void> _showOnAndroid(ChatPushMessage push) => _notifications.show(
  id: _notificationId,
  title: push.title,
  body: push.body,
  payload: push.conversationId,
  notificationDetails: NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(push.body),
      // The conversation id is the tag, so a new reply replaces the notification of the same conversation.
      tag: push.conversationId,
    ),
  ),
);

/// Receives BabylAI chat pushes with Firebase Messaging and reports the conversation of a tapped notification.
class ChatPush {
  ChatPush._();

  static final ChatPush instance = ChatPush._();

  bool _isReady = false;
  String? _pendingConversationId;
  ValueChanged<String>? _onConversationTapped;

  /// False when .env has no Firebase values; the example then runs with push off.
  bool get isReady => _isReady;

  Future<void> start() async {
    final options = _firebaseOptionsFromEnv();
    if (options == null) return;
    await Firebase.initializeApp(options: options);

    FirebaseMessaging.onBackgroundMessage(showChatPushInBackground);
    FirebaseMessaging.onMessage.listen(_showInForeground);
    FirebaseMessaging.onMessageOpenedApp.listen(_reportTapOn);
    // iOS shows the push itself; this keeps it visible while the app is in front.
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );

    if (defaultTargetPlatform == TargetPlatform.android) {
      await _notifications.initialize(
        settings: _androidSettings,
        onDidReceiveNotificationResponse: (response) =>
            _reportTap(response.payload),
      );
      final launch = await _notifications.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _reportTap(launch?.notificationResponse?.payload);
      }
    }

    final launchMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (launchMessage != null) _reportTapOn(launchMessage);

    _isReady = true;
  }

  /// The screen that opens conversations listens here; a tap that started the app is reported at once.
  void listenForTaps(ValueChanged<String> onConversationTapped) {
    _onConversationTapped = onConversationTapped;
    final pending = _pendingConversationId;
    _pendingConversationId = null;
    if (pending != null) onConversationTapped(pending);
  }

  /// Asks for the notification permission and tells the customer backend which token belongs to the user.
  Future<void> registerDevice({required String userId}) async {
    final backendUrl = dotenv.env['CUSTOMER_BACKEND_URL'] ?? '';
    if (backendUrl.isEmpty) {
      throw const ChatPushException('Set CUSTOMER_BACKEND_URL in .env');
    }

    final settings = await FirebaseMessaging.instance.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      throw const ChatPushException(
        'Notifications are not allowed for this app',
      );
    }

    final token = await FirebaseMessaging.instance.getToken();
    if (token == null) {
      throw const ChatPushException('Firebase gave no device token');
    }

    final response = await http.put(
      Uri.parse('${backendUrl.replaceFirst(RegExp(r'/+$'), '')}/v1/devices'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'userId': userId,
        'platform': defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android',
        'token': token,
      }),
    );
    if (response.statusCode != 204) {
      throw ChatPushException(
        'The customer backend answered ${response.statusCode}',
      );
    }
  }

  /// Removes the notification of a conversation that is now on the screen.
  Future<void> clear(String conversationId) async {
    if (!_isReady || defaultTargetPlatform != TargetPlatform.android) return;
    await _notifications.cancel(id: _notificationId, tag: conversationId);
  }

  void _showInForeground(RemoteMessage message) {
    final push = ChatPushMessage.from(message.data);
    if (push == null || defaultTargetPlatform != TargetPlatform.android) return;
    unawaited(_showOnAndroid(push));
  }

  void _reportTapOn(RemoteMessage message) =>
      _reportTap(ChatPushMessage.from(message.data)?.conversationId);

  void _reportTap(String? conversationId) {
    if (conversationId == null || conversationId.isEmpty) return;
    final listener = _onConversationTapped;
    if (listener == null) {
      _pendingConversationId = conversationId;
      return;
    }
    listener(conversationId);
  }

  FirebaseOptions? _firebaseOptionsFromEnv() {
    final platform = defaultTargetPlatform == TargetPlatform.iOS
        ? 'IOS'
        : 'ANDROID';
    final projectId = dotenv.env['FIREBASE_PROJECT_ID'] ?? '';
    final senderId = dotenv.env['FIREBASE_MESSAGING_SENDER_ID'] ?? '';
    final apiKey = dotenv.env['FIREBASE_${platform}_API_KEY'] ?? '';
    final appId = dotenv.env['FIREBASE_${platform}_APP_ID'] ?? '';
    if ([projectId, senderId, apiKey, appId].any((value) => value.isEmpty)) {
      return null;
    }
    return FirebaseOptions(
      projectId: projectId,
      messagingSenderId: senderId,
      apiKey: apiKey,
      appId: appId,
    );
  }
}
