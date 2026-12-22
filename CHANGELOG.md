# Changelog

All notable changes to this project will be documented in this file.

## 1.0.29 - 2026-12-22

- Add Flutter web support. The same Dart code shows the BabylAI web widget as a full-screen screen above the Flutter page, with the same layout as the Android and iOS SDKs, and you do not change `web/index.html`
- On web, the plugin loads the widget from `https://esm.sh`. The README section "Web Setup" lists the features that the web widget does not have

## 1.0.28 - 2026-12-19

- Update native Android SDK to 1.1.34
- Fix an Android crash when the user taps Camera in the chat and the app declares the `CAMERA` permission but does not have it. The SDK now asks for the permission first and shows a message if the user refuses

## 1.0.27 - 2026-12-12

- Update native Android and iOS SDKs to 1.1.33
- Add chat notifications support: the SDK tells BabylAI when the user is on the chat screen, so BabylAI calls your webhook only for replies the user did not see
- Add `openConversation()` to open one conversation by its id, for example after a notification tap. `onOpened` or `onFailed` reports the result
- Each SDK request has the header `X-BabylAI-Client`, so BabylAI calls the webhook only for chats from this plugin version or later
- The example app shows the full notification flow with `firebase_messaging`: it registers the device, shows the push and opens the conversation on a tap

## 1.0.26 - 2026-12-09

- Update native Android and iOS SDKs to 1.1.32
- Add chat history: pass `enableHistory: true` to `initialize()` to show a history button. Users can reread closed chats and continue an open chat, also after the app restarts
- The history list shows an Open or Closed label for each chat and reloads when the user pulls it down (on iOS, from iOS 16)
- A chat that the server closed shows "This chat is closed" in place of the input bar
- History finds the user from the token: send the same user object to `Auth/client/get-token` and as `userInfo`

## 1.0.25 - 2026-12-03

- Update native Android and iOS SDKs to 1.1.31
- Fix the first message waiting forever when the realtime connection is unavailable: the SDK retries with a time limit and shows Retry if it still cannot connect
- Send messages only while the realtime connection is live, so a reply is no longer lost after the network changes mid-chat
- Show the AI thinking indicator again in a new chat after a human agent session

## 1.0.24 - 2026-11-23

- Update native Android and iOS SDKs to 1.1.30
- **Breaking:** iOS minimum deployment target raised to 15.0 (required by the 1.1.30 iOS SDK)

## 1.0.23 - 2026-07-22

- Show an indicator when an agent joins the chat
- Update native Android and iOS SDKs to 1.1.19

## 1.0.22 - 2026-01-15

- Handle `end_session` action type to automatically close chat session

## 1.0.21 - 2026-01-15

- Redesign rating view
- Implement avatar custom logo (`logoSymbol` parameter in `ThemeConfig`)

## 1.0.20 - 2025-12-31

- Fix message decoding issue

## 1.0.19 - 2025-12-28

- Implement rating feature
- Fix RTL layout support
- Fix connection and messaging issues
- General bug fixes

## 1.0.18 - 2025-11-10

- Disable ripple effect

## 1.0.17 - 2025-11-05

- iOS: Fix error screen when getting token (localized error UI with retry/back; logs restored)

## 1.0.16 - 2025-11-04

- Update iOS SDK to version 1.0.41: Support iPad layout

## 1.0.15 - 2025-11-02

- Fix iOS podspec file name to match package name (`babylai.podspec`)
- Update podspec version to sync with package version
- iOS: CocoaPods integration now works correctly with pub.dev installation

## 1.0.14 - 2025-10-30

- Rename package to `babylai` on pub.dev
- Update README installation to use `babylai: ^1.0.14`
- Replace import paths to `package:babylai/babylai_flutter.dart`
- Add concrete LICENSE file (proprietary terms)
- Add initial CHANGELOG and metadata cleanup

## 1.0.13+5 - 2025-10-30

- Initial release on pub.dev
- Flutter plugin for BabylAI native Android and iOS SDKs
- Added BabylAI chat launch APIs: `launchChat`, `launchActiveChat`
- Initialization API with environment config, token callback, and callbacks for messages and errors
- Dynamic language switching at runtime (English LTR, Arabic RTL)
- Light/Dark theme support and runtime theme switching
- Advanced theme customization (primary/secondary colors for light and dark, custom header logo)
- Message receiving callback for custom notification handling
- Comprehensive error handling with standardized error codes
- Android: automatic dependency resolution via Maven Central and ProGuard rules
- iOS: Swift Package support, iOS 13+ minimum
- Documentation updates and complete usage examples


