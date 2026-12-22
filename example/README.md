# babylai_flutter_example

Demonstrates how to use the babylai_flutter plugin.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Run the example

Copy `.env.example` to `.env`. Set `SCREEN_ID`, and set `TOKEN_URL` to the address on your backend that gives the chat token. The example sends `POST` with `{ "user": { "id": "..." } }` and reads `token` from the answer.

Your backend holds the BabylAI API key. Never put the key in `.env`: the app packs that file, so everyone can read it.

## Chat notifications (optional)

The example shows the full flow in `lib/chat_push.dart`: it gets the push with `firebase_messaging`, shows it, and opens the conversation when the user taps it.

1. In `.env`, set `CUSTOMER_BACKEND_URL` and the `FIREBASE_` values from your Firebase project. Without them the example runs with push off.
2. Run the app and tap **Register this device for notifications**. The example sends the device token and the user id to `PUT <CUSTOMER_BACKEND_URL>/v1/devices`.
3. Start a chat, leave the chat screen and wait for a reply. BabylAI calls the webhook on your server, and your server sends the push.
4. Tap the notification. The example calls `BabylaiFlutter.openConversation` with the `conversationId` from the push.

The push has these data fields: `babylai` (`true`), `conversationId`, `title` and `body`.

- **Android:** the server sends data only, and the example builds the notification with `flutter_local_notifications`.
- **iOS:** the server sends an alert, and iOS shows it. Upload an APNs key to your Firebase project and build with the Push Notifications capability.
