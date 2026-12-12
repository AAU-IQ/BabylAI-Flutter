package iq.aau.babylai_flutter

import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.setValue
import iq.aau.babylai.android.babylaisdk.BabylAI
import iq.aau.babylai.android.babylaisdk.BabylAITheme
import iq.aau.babylai.android.babylaisdk.core.errors.BabylAIError
import iq.aau.babylai.android.babylaisdk.core.errors.ConversationOpenFailure

class BabylAIHostActivity : ComponentActivity() {
    private var requestSerial by mutableIntStateOf(0)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val errorHandler: (BabylAIError) -> Unit = { error ->
            sendToFlutter("onError", mapOf(
                "code" to error.javaClass.simpleName,
                "message" to error.userFriendlyMessage,
                "details" to error.recoverySuggestion
            ))
        }

        setContent {
            // Each request shows its screen from the start, so a second request for one conversation opens it again.
            key(requestSerial) {
                val screenId = intent.getStringExtra(EXTRA_SCREEN_ID) ?: ""
                val isDirect = intent.getBooleanExtra(EXTRA_IS_DIRECT, false)
                val conversationId = intent.getStringExtra(EXTRA_CONVERSATION_ID)
                val theme = if (intent.getStringExtra(EXTRA_THEME) == "dark") BabylAITheme.DARK else BabylAITheme.LIGHT

                if (conversationId != null) {
                    BabylAI.shared.conversationView(
                        conversationId = conversationId,
                        theme = theme,
                        onOpened = { openedId, isClosed ->
                            sendToFlutter("onConversationOpened", mapOf(
                                "conversationId" to openedId,
                                "isClosed" to isClosed
                            ))
                        },
                        onFailed = { failedId, failure ->
                            sendToFlutter("onConversationOpenFailed", mapOf(
                                "conversationId" to failedId,
                                "failure" to failure.wireName
                            ))
                            finish()
                        },
                        onErrorReceived = errorHandler,
                        onDismiss = { finish() }
                    )
                } else if (isDirect) {
                    BabylAI.shared.presentActiveChat(
                        theme = theme,
                        screenId = screenId,
                        onErrorReceived = errorHandler,
                        onDismiss = { finish() }
                    )
                } else {
                    BabylAI.shared.viewer(
                        theme = theme,
                        isDirect = false,
                        screenId = screenId,
                        onErrorReceived = errorHandler,
                        onDismiss = { finish() }
                    )
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        requestSerial++
    }

    private fun sendToFlutter(method: String, arguments: Map<String, Any?>) {
        val methodChannel = BabylaiFlutterPlugin.getMethodChannel() ?: return
        Handler(Looper.getMainLooper()).post { methodChannel.invokeMethod(method, arguments) }
    }

    companion object {
        const val EXTRA_SCREEN_ID = "screen_id"
        const val EXTRA_IS_DIRECT = "is_direct"
        const val EXTRA_THEME = "theme"
        const val EXTRA_CONVERSATION_ID = "conversation_id"
    }
}

private val ConversationOpenFailure.wireName: String
    get() = when (this) {
        ConversationOpenFailure.InvalidId -> "invalidId"
        ConversationOpenFailure.NotInitialized -> "notInitialized"
        ConversationOpenFailure.NotFound -> "notFound"
        ConversationOpenFailure.HistoryDisabled -> "historyDisabled"
        ConversationOpenFailure.AuthenticationFailed -> "authenticationFailed"
    }
