package uz.aisurface.firiblock

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log

/**
 * Notification listener for the APK-receipt warning feature.
 *
 * - Only inspects notifications from the messenger packages we care about
 *   (cheap filter on `packageName` first).
 * - Forwards (sourcePackage, title, text, subText, postTime) to Flutter via
 *   [NotificationListenerBridge]. The body text is consumed for classification
 *   in Dart and is NEVER persisted (privacy posture).
 * - The fine-grained classification (filename detection, language-specific
 *   keyword matching) lives in Dart.
 */
class NotificationListener : NotificationListenerService() {
    companion object {
        private const val TAG = "AmuhNotifListener"

        /**
         * Restrict event forwarding to known consumer messengers.
         * Updating this list does not require a Play submission.
         */
        val ALLOWED_MESSENGERS = setOf(
            "org.telegram.messenger",
            "org.telegram.messenger.web",
            "org.thunderdog.challegram",
            "com.whatsapp",
            "com.whatsapp.w4b",
            "com.viber.voip",
            "com.imo.android.imoim",
            "org.thoughtcrime.securesms",
            "com.facebook.orca",
            "com.google.android.apps.messaging",
            "com.skype.raider",
            "jp.naver.line.android",
            "com.kakao.talk",
            // Phase 7 expansion:
            "ru.ok.messages",       // TamTam (popular in CIS)
            "com.discord",           // Discord
            "com.zing.zalo",         // Zalo
            "com.tencent.mm",        // WeChat
        )
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        Log.d(TAG, "Notification listener connected")
        NotificationListenerBridge.notifyListenerStatus(true)
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        Log.d(TAG, "Notification listener disconnected")
        NotificationListenerBridge.notifyListenerStatus(false)
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val pkg = sbn.packageName ?: return
        if (!ALLOWED_MESSENGERS.contains(pkg)) return

        try {
            val extras = sbn.notification.extras
            val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
            val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()
            val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()
            val conversationTitle =
                extras.getCharSequence(Notification.EXTRA_CONVERSATION_TITLE)?.toString()

            val event = mapOf(
                "sourcePackage" to pkg,
                "title" to title,
                "text" to text,
                "subText" to subText,
                "conversationTitle" to conversationTitle,
                "postTime" to sbn.postTime,
            )
            NotificationListenerBridge.emit(event)
        } catch (e: Exception) {
            Log.w(TAG, "Failed to forward notification: ${e.message}")
        }
    }
}
