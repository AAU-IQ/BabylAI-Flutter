<p align="center">
  <img src="https://babylai.net/assets/logo-BdByHTQ3.svg" alt="BabylAI Logo" height="200"/>
</p>

# BabylAI Flutter

A Flutter plugin that provides seamless integration with BabylAI's native Android and iOS SDKs, enabling AI-powered chat functionality in your Flutter applications. On Flutter web, the plugin shows the BabylAI web widget.

## Features

- 🚀 Easy integration with BabylAI chat
- 🌓 Support for light and dark themes
- 🎨 **Advanced Theme Customization** - Custom brand colors for light and dark themes
- 🖼️ **Custom Logo Support** - Replace header logo with your brand logo
- 🌍 **Dynamic Language Switching** - Runtime language change (English and Arabic with RTL)
- 📬 Message receiving callback for custom notification handling
- ⚠️ **Comprehensive Error Handling** - Global error callbacks for all SDK errors
- ⚡ Quick access to active chats
- 🕘 **Chat History** - Users reread past chats and continue an open chat, also after the app restarts
- 🔔 **Chat Notifications** - BabylAI calls your webhook for replies the user did not see, and a notification tap opens the conversation
- 🏗️ Environment-based configuration (Production/Development with logging control)
- 🔒 Secure, predefined API endpoints
- 📱 Native performance on both iOS and Android
- 🌐 **Flutter Web** - The same Dart code shows the BabylAI web widget (see [Web Setup](#web-setup))

## Installation

### Option 1: Install from GitHub (Recommended)

Add this to your package's `pubspec.yaml` file:

```yaml
dependencies:
  babylai_flutter: ^1.0.29
```

Then run:

```bash
flutter pub get
```

### Platform-Specific Setup

#### iOS Setup

> **📖 For detailed iOS setup instructions, see the [iOS Setup Guide](IOS_SETUP.md)**

Quick setup:

1. **Add BabylAI iOS SDK as a Swift Package**

   In Xcode:
   - Open `ios/Runner.xcworkspace`
   - File → Add Packages...
   - Enter the repository URL: `https://github.com/AAU-IQ/BabylAI-iOS.git`
   - Select the latest version
   - Add the `BabylAI` product to your Runner target

2. **Update minimum iOS version**

   Ensure your `ios/Podfile` has a minimum deployment target of iOS 15.0:

   ```ruby
   platform :ios, '15.0'
   ```

3. **Run pod install**

   ```bash
   cd ios
   pod install
   cd ..
   ```

For troubleshooting and advanced configuration, refer to the [complete iOS setup guide](IOS_SETUP.md).

#### Android Setup

✅ **No setup required!** The Android SDK is automatically downloaded from Maven Central.

**Only requirement:** Ensure your `android/app/build.gradle` has a minimum SDK version of 24:

```gradle
android {
    defaultConfig {
        minSdkVersion 24
        // ...
    }
}
```

The plugin automatically:
- Downloads the BabylAI Android SDK from Maven Central (`io.github.aau-iq:babylai-android-sdk`)
- Configures all necessary dependencies
- Applies ProGuard rules for release builds

#### Web Setup

✅ **No setup required!** You use the same Dart code as on Android and iOS, and you do not change `web/index.html`.

The plugin loads the BabylAI web widget from `https://esm.sh` when the app starts. `launchChat()` shows it as a full-screen screen above your Flutter page, with the same layout as the Android and iOS SDKs: the help screen with the option cards, the chat, the end-chat dialog and the rating in the chat. The widget shows no floating button and no "Powered by" footer. If your site has a Content Security Policy, allow `https://esm.sh` for scripts and styles. The widget also loads its font from Google Fonts and connects to the BabylAI API and to Ably.

> **⚠️ Token on web:** all files of a web app are public. Do not put your BabylAI API key in the app. In `tokenCallback`, get the token from your own server.

The web widget does not have all the features of the native SDKs:

| API | On web |
| --- | --- |
| `updateTheme()` and the `theme` parameters | No effect. The widget has no dark theme |
| `ThemeConfig` | Only `primaryColorHex` applies |
| `enableHistory` | No effect. The widget has no chat history |
| `openConversation()` | Calls `onFailed` with `BabylAIConversationOpenFailure.historyDisabled` |
| `launchActiveChat()` | Opens the active chat. If there is no active chat, the help screen shows |
| `ThemeConfig` logos | No effect. The chat header and the assistant avatar show the BabylAI logo |
| "Powered by BabylAI" | Not shown |
| `reset()` | Removes the widget and its stored token. It does not end the active chat on the server |
| `onError` | Reports `BABYLAI_NET_1002` when the widget does not load and `BABYLAI_AUTH_2004` when your token callback fails |

If the widget does not load, `launchChat()` throws a `PlatformException` with the code `BABYLAI_NET_1002`.

## Usage

### 1. Initialize BabylAI with Environment Configuration

First, initialize BabylAI with the appropriate environment configuration and set up the token callback:

```dart
import 'package:flutter/material.dart';
import 'package:babylai/babylai_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize BabylAI with environment configuration and custom theming
  await BabylaiFlutter.initialize(
    environmentConfig: EnvironmentConfig.production(
      enableLogging: false, // Enable for debugging, disable in production
    ),
    locale: BabylAILocale.english, // or .arabic
    userInfo: {
      'userId': 'user_123',
      'name': 'John Doe',
      'email': 'john@example.com',
    },
    enableHistory: true, // Optional: show the chat history button (see Chat History)
    themeConfig: const ThemeConfig(
      primaryColorHex: '#4A6741',           // Elegant forest green for light theme
      secondaryColorHex: '#D4AF37',         // Sophisticated gold for light theme
      primaryColorDarkHex: '#81C784',       // Soft sage green for dark theme
      secondaryColorDarkHex: '#F9D71C',     // Warm amber for dark theme
      headerLogo: 'your_custom_logo',       // Optional: Your brand logo
    ),
    tokenCallback: () async {
      // Fetch and return your authentication token
      return await getAuthToken();
    },
    onMessageReceived: (message) {
      // Optional: Handle global incoming messages
      print('New message: $message');
    },
    onError: (code, message, details) {
      // Optional: Handle global errors
      print('❌ Error [$code]: $message - $details');
    },
  );

  runApp(const MyApp());
}

Future<String> getAuthToken() async {
  // Example: Fetch token from your backend
  final response = await http.post(
    Uri.parse('https://api.example.com/auth/token'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'apiKey': 'YOUR_API_KEY'}),
  );
  
  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    return data['token'] as String;
  }
  
  throw Exception('Failed to get token');
}
```

> ⚠️ **Important**: You must call `BabylaiFlutter.initialize()` before using any other BabylAI functionality. Failure to do so will result in authentication errors when trying to launch the chat interface.

### Environment Configuration

The plugin supports two environments with optional logging:

- **Production**: Uses production API endpoints, logging disabled by default
- **Development**: Uses development API endpoints, logging enabled by default

You can create environment configurations using factory methods:

```dart
// Production environment (logging disabled by default)
final productionConfig = EnvironmentConfig.production();

// Production environment with logging enabled (for debugging)
final productionConfigWithLogging = EnvironmentConfig.production(
  enableLogging: true,
);

// Development environment (logging enabled by default)
final developmentConfig = EnvironmentConfig.development();

// Development environment with logging disabled
final customDevConfig = EnvironmentConfig.development(
  enableLogging: false,
);
```

### Dynamic Language Switching

The BabylAI SDK supports dynamic language switching without requiring re-initialization. You can change the language at runtime and the SDK will update all text content and layout direction accordingly.

#### Setting Language Dynamically

```dart
// Switch to Arabic with RTL support
await BabylaiFlutter.updateLocale(BabylAILocale.arabic);

// Switch back to English with LTR support
await BabylaiFlutter.updateLocale(BabylAILocale.english);

// Get current locale
final currentLocale = await BabylaiFlutter.getLocale();
```

#### Example with UI Controls

```dart
class LanguageSwitcher extends StatefulWidget {
  @override
  _LanguageSwitcherState createState() => _LanguageSwitcherState();
}

class _LanguageSwitcherState extends State<LanguageSwitcher> {
  bool _isArabic = false;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: const Text('Arabic Language'),
      value: _isArabic,
      onChanged: (enabled) async {
        // Update SDK language dynamically
        await BabylaiFlutter.updateLocale(
          enabled ? BabylAILocale.arabic : BabylAILocale.english,
        );
        setState(() {
          _isArabic = enabled;
        });
      },
    );
  }
}
```

#### Language Features

- **English (BabylAILocale.english)**:
  - Left-to-right (LTR) layout direction
  - English text content and labels
  - Western number formatting

- **Arabic (BabylAILocale.arabic)**:
  - Right-to-left (RTL) layout direction
  - Arabic text content and labels
  - Arabic/Eastern number formatting
  - Proper RTL text alignment

#### Notes

- Language changes take effect immediately in active SDK views
- The locale setting persists across SDK sessions
- RTL layout automatically adjusts all UI components, icons, and navigation
- No re-initialization required when switching languages

### 2. Basic Implementation

Here's a simple example of how to integrate BabylAI in your Flutter app:

```dart
import 'package:flutter/material.dart';
import 'package:babylai/babylai_flutter.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('BabylAI Chat')),
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            await BabylaiFlutter.launchChat(
              onMessageReceived: (message) {
                // Handle new message notifications
                print('New message: $message');
              },
            );
          },
          child: const Text('Open BabylAI Chat'),
        ),
      ),
    );
  }
}
```

### 3. Advanced Implementation

For a more complete implementation with theme and language switching:

```dart
class BabylAIExample extends StatefulWidget {
  const BabylAIExample({super.key});

  @override
  State<BabylAIExample> createState() => _BabylAIExampleState();
}

class _BabylAIExampleState extends State<BabylAIExample> {
  BabylAITheme _currentTheme = BabylAITheme.light;
  BabylAILocale _currentLocale = BabylAILocale.english;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('BabylAI Example')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () async {
                await BabylaiFlutter.launchChat(
                  onMessageReceived: (message) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('New message: $message')),
                    );
                  },
                );
              },
              child: const Text('Launch BabylAI Chat'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                await BabylaiFlutter.launchActiveChat(
                  onMessageReceived: (message) {
                    // Handle messages for active chat
                    print('Active chat message: $message');
                  },
                );
              },
              child: const Text('Launch Active Chat'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                final newTheme = _currentTheme == BabylAITheme.light
                    ? BabylAITheme.dark
                    : BabylAITheme.light;
                await BabylaiFlutter.updateTheme(newTheme);
                setState(() {
                  _currentTheme = newTheme;
                });
              },
              child: Text(
                'Switch to ${_currentTheme == BabylAITheme.light ? "Dark" : "Light"} Theme',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                final newLocale = _currentLocale == BabylAILocale.english
                    ? BabylAILocale.arabic
                    : BabylAILocale.english;
                await BabylaiFlutter.updateLocale(newLocale);
                setState(() {
                  _currentLocale = newLocale;
                });
              },
              child: Text(
                'Switch to ${_currentLocale == BabylAILocale.english ? "Arabic" : "English"}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

### 4. Chat History

Set `enableHistory: true` in `initialize()` to show a history button:

- In the help screen header, for a help screen with an options menu.
- In the chat bar, for a direct-assistant help screen.

The history screen:

- Lists the user's chats. Each chat shows an **Open** or **Closed** label, the date and the last message.
- Reloads when the user pulls the list down (on iOS, from iOS 16).
- Opens a closed chat read-only, with "This chat is closed" in place of the input bar.
- Resumes an open chat live. The user can send messages and end the chat, also after the app was closed and opened again.

History finds the user from the token. Send the same user object in the `user` field of your `Auth/client/get-token` request and as `userInfo`. Include the identity field that your tenant uses, for example `id`:

```dart
const user = {'id': 'customer-42', 'name': 'John Doe'};

Future<String> fetchToken() async {
  final response = await http.post(
    Uri.parse('$baseUrl/Auth/client/get-token'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'apiKey': apiKey, 'tenantId': tenantId, 'user': user}),
  );
  return jsonDecode(response.body)['token'] as String;
}

await BabylaiFlutter.initialize(
  environmentConfig: EnvironmentConfig.production(),
  locale: BabylAILocale.english,
  userInfo: user,
  enableHistory: true,
  tokenCallback: fetchToken,
);
```

When a chat is closed on the server, the open chat screen also shows "This chat is closed" in place of the input bar.

### 5. Chat Notifications

The plugin has no push code. BabylAI calls a webhook on your server when the user is not on the chat screen. Your server sends the push with your push service, and your app opens the conversation when the user taps the notification.

**What the plugin does without your help**

- **Presence.** While the chat screen is on the screen, the app is active, the chat is open and the connection is live, the SDK tells BabylAI that the user is reading. BabylAI then sends no webhook call. When one of these stops, the SDK tells BabylAI that the user left.
- **Client mark.** Each SDK request has the header `X-BabylAI-Client`, with the value `android-sdk` or `ios-sdk`. BabylAI calls your webhook only for chats that have this mark, so chats from an older plugin version cause no call. Turn the webhook on in the dashboard only after your app has the plugin version with this feature.

**Open a conversation from a notification**

Put the `conversationId` from the webhook call in your push. When the user taps the notification, call `initialize()` as usual, then call:

```dart
await BabylaiFlutter.openConversation(
  conversationId: conversationId,
  theme: BabylAITheme.light,
  onOpened: (conversationId, isClosed) {
    // The conversation is on the screen. Clear its notifications here.
    // isClosed == true: support closed it, and the SDK shows it as read only.
  },
  onFailed: (conversationId, failure) {
    // The conversation cannot open. Show your usual support screen.
  },
);
```

With `firebase_messaging`, call it from `FirebaseMessaging.onMessageOpenedApp` and, for an app that the tap started, with the message from `FirebaseMessaging.instance.getInitialMessage()`. The example app shows the full flow in [`example/lib/chat_push.dart`](example/lib/chat_push.dart).

If a different SDK screen is on the screen, the SDK shows the conversation in its place.

| `BabylAIConversationOpenFailure` | Cause |
|---|---|
| `notInitialized` | `initialize()` was not called. |
| `invalidId` | The id is empty or is not a UUID. |
| `notFound` | The conversation does not exist, or it belongs to a different user. |
| `historyDisabled` | Chat history is off for your tenant. |
| `authenticationFailed` | The token callback failed, or BabylAI refused the token. |

When there is no connection, the SDK shows an error with a retry button. It does not call `onFailed`.

BabylAI finds the user from the token. Send the same `user` object, with your fixed user id, each time your server asks for a token. A conversation opens only for its owner.

**What your server does**

1. Check `X-BabylAI-Signature`: it is `sha256=` plus the hex HMAC-SHA256 of `<X-BabylAI-Timestamp>.<raw body>`, with the signing secret from the dashboard.
2. Refuse a call with a timestamp that is more than five minutes old.
3. Ignore an `X-BabylAI-Event-Id` that you handled before. BabylAI sends the same id again on a retry.
4. Answer in five seconds, then send the push with the `conversationId` to the devices of the user in `userId`.

## Customization

### Theme Configuration

The BabylAI SDK supports comprehensive theme customization with separate colors for light and dark modes:

```dart
await BabylaiFlutter.initialize(
  // ... other parameters
  themeConfig: const ThemeConfig(
    // Light theme colors
    primaryColorHex: '#4A6741',      // Main buttons, customer chat bubbles
    secondaryColorHex: '#D4AF37',    // Agent chat bubbles, secondary elements
    
    // Dark theme colors (optional, falls back to light theme colors if not provided)
    primaryColorDarkHex: '#81C784',   // Primary color for dark theme
    secondaryColorDarkHex: '#F9D71C', // Secondary color for dark theme
    
    // Custom logo (optional)
    headerLogo: 'company_logo',       // Your brand logo
    logoSymbol: 'company_icon',       // Small icon for chat avatars
  ),
);
```

**What gets customized:**
- **Primary Color**: Main buttons, customer chat bubbles, navigation bars, focus colors
- **Secondary Color**: Agent chat bubbles, secondary elements, accent colors
- **Container Colors**: Automatically generated lighter/darker variants for backgrounds
- **Header Logo**: Replaces the default BabylAI logo in the interface
- **Logo Symbol**: Small icon for chat avatars (falls back to headerLogo if not provided)

### Custom Logo

You can customize the header logo displayed in the BabylAI chat interface:

**Platform-specific setup:**

- **iOS**: Add your logo to `ios/Runner/Assets.xcassets` as an image set named `company_logo`, OR use a Flutter asset path like `assets/images/logo.png`
- **Android**: Add your logo to `android/app/src/main/res/drawable/` as `company_logo.png` or `company_logo.xml` (SVG as vector drawable). Reference by name only: `company_logo`

## API Reference

### BabylaiFlutter Class

#### Methods

##### `initialize()`

Initialize the BabylAI SDK with configuration.

```dart
static Future<void> initialize({
  required EnvironmentConfig environmentConfig,
  required BabylAILocale locale,
  Map<String, dynamic> userInfo = const {},
  required Future<String> Function() tokenCallback,
  void Function(String message)? onMessageReceived,
  void Function(String code, String message, String details)? onError,
  ThemeConfig? themeConfig,
  bool enableHistory = false,
})
```

**Parameters:**
- `environmentConfig`: The environment configuration (use `EnvironmentConfig.production()` or `EnvironmentConfig.development()`)
- `locale`: The language locale (`.english` or `.arabic`)
- `userInfo`: Optional user information map
- `tokenCallback`: Async function that returns the authentication token
- `onMessageReceived`: Optional global callback for handling new messages
- `onError`: Optional global callback for handling errors
- `themeConfig`: Optional theme configuration for custom branding
- `enableHistory`: Shows the chat history button. Default `false`. See [Chat History](#4-chat-history)

##### `launchChat()`

Launch the BabylAI chat interface.

```dart
static Future<void> launchChat({
  void Function(String)? onMessageReceived,
})
```

**Parameters:**
- `onMessageReceived`: Optional callback for handling new messages

##### `launchActiveChat()`

Launch directly into the active chat.

```dart
static Future<void> launchActiveChat({
  void Function(String)? onMessageReceived,
})
```

**Parameters:**
- `onMessageReceived`: Optional callback for handling new messages

##### `openConversation()`

Open one conversation by its id, for example after a notification tap. See [Chat Notifications](#5-chat-notifications).

```dart
static Future<void> openConversation({
  required String conversationId,
  BabylAITheme? theme,
  void Function(String conversationId, bool isClosed)? onOpened,
  void Function(String conversationId, BabylAIConversationOpenFailure failure)? onFailed,
})
```

**Parameters:**
- `conversationId`: The `conversationId` from the BabylAI webhook call
- `theme`: Optional theme, defaults to the last used theme
- `onOpened`: Called when the conversation is on the screen. `isClosed` is `true` for a closed conversation, which the SDK shows as read only
- `onFailed`: Called when the conversation cannot open

##### `updateTheme()`

Update the chat theme dynamically.

```dart
static Future<void> updateTheme(BabylAITheme theme)
```

**Parameters:**
- `theme`: The theme to apply (`.light` or `.dark`)

##### `updateLocale()`

Update the chat language dynamically without re-initialization.

```dart
static Future<void> updateLocale(BabylAILocale locale)
```

**Parameters:**
- `locale`: The locale to apply (`.english` or `.arabic`)

##### `getLocale()`

Get the currently selected SDK language.

```dart
static Future<BabylAILocale> getLocale()
```

**Returns:** The current locale setting

##### `reset()`

Reset SDK state: close active chat session, clear stored credentials.

```dart
static Future<void> reset()
```

### Classes and Enums

#### EnvironmentConfig

Environment configuration for the BabylAI SDK.

```dart
// Factory constructors
EnvironmentConfig.production({bool enableLogging = false})
EnvironmentConfig.development({bool enableLogging = true})
```

**Properties:**
- `environment`: The environment type (production or development)
- `enableLogging`: Whether to enable SDK logging

#### ThemeConfig

Theme configuration for custom branding.

```dart
const ThemeConfig({
  String? primaryColorHex,
  String? secondaryColorHex,
  String? primaryColorDarkHex,
  String? secondaryColorDarkHex,
  String? headerLogo,
})
```

#### BabylAIEnvironment

- `production`: Production environment
- `development`: Development environment

#### BabylAILocale

- `english`: English language with LTR layout
- `arabic`: Arabic language with RTL layout

#### BabylAITheme

- `light`: Light theme
- `dark`: Dark theme

#### BabylAIConversationOpenFailure

- `notInitialized`: `initialize()` was not called
- `invalidId`: The id is empty or is not a UUID
- `notFound`: The conversation does not exist, or it belongs to a different user
- `historyDisabled`: Chat history is off for the tenant
- `authenticationFailed`: The token callback failed, or BabylAI refused the token

## Complete Example

```dart
import 'package:flutter/material.dart';
import 'package:babylai/babylai_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize BabylAI with full configuration
  await BabylaiFlutter.initialize(
    environmentConfig: EnvironmentConfig.production(
      enableLogging: true, // Enable for debugging
    ),
    locale: BabylAILocale.english,
    userInfo: {
      'userId': 'user_123',
      'name': 'John Doe',
      'email': 'john@example.com',
    },
    themeConfig: const ThemeConfig(
      primaryColorHex: '#4A6741',
      secondaryColorHex: '#D4AF37',
      primaryColorDarkHex: '#81C784',
      secondaryColorDarkHex: '#F9D71C',
      headerLogo: 'company_logo',
      logoSymbol: 'company_icon',  // Small icon for chat avatars
    ),
    tokenCallback: () async {
      // Fetch token from your backend
      final response = await http.post(
        Uri.parse('https://api.example.com/auth/token'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'apiKey': 'YOUR_API_KEY'}),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['token'] as String;
      }
      
      return '';
    },
    onMessageReceived: (message) {
      print('📨 New message: $message');
    },
    onError: (code, message, details) {
      print('❌ Error [$code]: $message');
    },
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BabylAI Demo',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  BabylAITheme _theme = BabylAITheme.light;
  BabylAILocale _locale = BabylAILocale.english;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('BabylAI Flutter Plugin')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () async {
                await BabylaiFlutter.launchChat(
                  onMessageReceived: (message) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('New message: $message')),
                    );
                  },
                );
              },
              child: const Text('Open Chat'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                await BabylaiFlutter.launchActiveChat();
              },
              child: const Text('Open Active Chat'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                final newTheme = _theme == BabylAITheme.light
                    ? BabylAITheme.dark
                    : BabylAITheme.light;
                await BabylaiFlutter.updateTheme(newTheme);
                setState(() {
                  _theme = newTheme;
                });
              },
              child: Text(
                'Switch to ${_theme == BabylAITheme.light ? "Dark" : "Light"} Theme',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                final newLocale = _locale == BabylAILocale.english
                    ? BabylAILocale.arabic
                    : BabylAILocale.english;
                await BabylaiFlutter.updateLocale(newLocale);
                setState(() {
                  _locale = newLocale;
                });
              },
              child: Text(
                'Switch to ${_locale == BabylAILocale.english ? "Arabic" : "English"}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

## Token Callback

The token callback is essential for authentication with the BabylAI service. The callback should:

1. Make an API request to get a fresh token
2. Parse the response correctly (the token is at the root level with key "token")
3. Return the token as a string
4. Handle errors appropriately

Example token response structure:
```json
{
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "expiresIn": 900
}
```

### Automatic Token Refresh

The plugin automatically handles token expiration by:

1. Detecting 401 (Unauthorized) or 403 (Forbidden) HTTP errors
2. Automatically calling your token callback to get a fresh token
3. Storing the new token for subsequent requests

This ensures that your users won't experience disruptions when their token expires during a session.

## Message Handling

The plugin provides a callback for handling new messages through the `onMessageReceived` parameter. You can implement your own notification system or message handling logic. Here's an example of how you might handle new messages:

```dart
await BabylaiFlutter.initialize(
  // ... other configuration
  onMessageReceived: (message) {
    // Implement your preferred notification system
    // For example, using local notifications package
    showCustomNotification(message);
  },
);
```

## Error Handling

The BabylAI SDK provides comprehensive error handling with categorized error codes, detailed descriptions, and recovery suggestions. All errors are mapped to standardized error instances with unique error codes for easy documentation and debugging.

### Setting Up Error Handling

```dart
await BabylaiFlutter.initialize(
  // ... other configuration
  onError: (code, message, details) {
    print('Error Code: $code');
    print('Description: $message');
    print('Details: $details');
    
    // Handle specific error types
    if (code.contains('BABYLAI_AUTH')) {
      // Authentication error - refresh token or re-authenticate
      handleAuthError();
    } else if (code.contains('BABYLAI_NET')) {
      // Network error - show retry option
      showNetworkError();
    } else if (code.contains('BABYLAI_CFG')) {
      // Configuration error - check initialization
      reinitializeSDK();
    }
  },
);
```

### Error Categories

#### Network Errors (1000-1999)
- **BABYLAI_NET_1001**: Connection timeout
- **BABYLAI_NET_1002**: Server unavailable
- **BABYLAI_NET_1003**: Invalid response
- **BABYLAI_NET_[statusCode]**: Request failed with specific HTTP status code

#### Authentication Errors (2000-2999)
- **BABYLAI_AUTH_2001**: Authentication failed
- **BABYLAI_AUTH_2002**: Token expired
- **BABYLAI_AUTH_2003**: Invalid token
- **BABYLAI_AUTH_2004**: Token refresh failed
- **BABYLAI_AUTH_2005**: Unauthorized access

#### Configuration Errors (3000-3999)
- **BABYLAI_CFG_3001**: SDK not initialized
- **BABYLAI_CFG_3002**: Invalid configuration
- **BABYLAI_CFG_3003**: Missing required parameter
- **BABYLAI_CFG_3004**: Invalid environment

#### Data Errors (4000-4999)
- **BABYLAI_DATA_4001**: Data parsing error
- **BABYLAI_DATA_4002**: Invalid data format
- **BABYLAI_DATA_4003**: Data not found
- **BABYLAI_DATA_4004**: Data corrupted

#### UI Errors (5000-5999)
- **BABYLAI_UI_5001**: View presentation failed
- **BABYLAI_UI_5002**: Theme configuration error
- **BABYLAI_UI_5003**: Localization error

### Best Practices

1. **Always set an error callback** to handle SDK errors gracefully
2. **Use error codes** for documentation and support
3. **Implement error code-based handling** for better user experience
4. **Log errors** for debugging and analytics
5. **Provide recovery suggestions** to users when possible
6. **Test error scenarios** to ensure proper error handling

## Troubleshooting

### iOS Issues

**Issue**: BabylAI Swift Package not found
- **Solution**: Manually add the BabylAI Swift Package in Xcode as described in the iOS Setup section

**Issue**: Minimum deployment target error
- **Solution**: Ensure your `ios/Podfile` has `platform :ios, '15.0'` or higher

**Issue**: Pod install fails
- **Solution**: Try `cd ios && pod deintegrate && pod install`

### Android Issues

**Issue**: Failed to resolve BabylAI Android SDK
- **Solution**: Check your internet connection and ensure the Maven repository is accessible
- **Alternative**: The plugin will fallback to JitPack automatically

**Issue**: Minimum SDK version error
- **Solution**: Set `minSdkVersion 24` in `android/app/build.gradle`

**Issue**: Release build crash with `ClassNotFoundException`
- **Solution**: The plugin includes ProGuard rules automatically. If you still experience issues, ensure your app's `proguard-rules.pro` includes:
  ```proguard
  -keep class io.ably.** { *; }
  -keep class org.msgpack.** { *; }
  -keep class org.java_websocket.** { *; }
  ```

**Issue**: Network permission error
- **Solution**: The plugin automatically adds INTERNET permission, but verify your app's manifest has:
  ```xml
  <uses-permission android:name="android.permission.INTERNET" />
  ```

### General Issues

**Issue**: Token authentication fails
- **Solution**: 
  1. Verify your token callback returns a valid JWT token
  2. Check that the token response structure matches: `{"token": "..."}`
  3. Enable logging to see network requests: `EnvironmentConfig.production(enableLogging: true)`

**Issue**: Messages not received
- **Solution**: Ensure `onMessageReceived` callback is properly set up during initialization or when launching chat

**Issue**: Language/theme changes not applied
- **Solution**: Call `updateLocale()` or `updateTheme()` after initialization

## Contributing

For issues or feature requests, please visit the [issue tracker](https://github.com/AAU-IQ/BabylAI-Flutter/issues).

## License

Copyright © 2025 BabylAI

This software is provided under a custom license agreement. Usage is permitted only with explicit authorization from BabylAI. This software may not be redistributed, modified, or used in derivative works without written permission from BabylAI.

All rights reserved.

## Support

For support, please contact: info@babylai.net

## Related Links

- [BabylAI Website](https://babylai.net)
- [BabylAI Flutter Plugin Repository](https://github.com/AAU-IQ/BabylAI-Flutter)
- [BabylAI Android SDK](https://github.com/AAU-IQ/BabylAI-Android)
- [BabylAI iOS SDK](https://github.com/AAU-IQ/BabylAI-iOS)
