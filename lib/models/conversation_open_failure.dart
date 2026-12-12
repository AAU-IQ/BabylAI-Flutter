/// Why [BabylaiFlutter.openConversation] could not open a conversation; the app shows its own support screen.
enum BabylAIConversationOpenFailure {
  invalidId,
  notInitialized,
  notFound,
  historyDisabled,
  authenticationFailed,
}
