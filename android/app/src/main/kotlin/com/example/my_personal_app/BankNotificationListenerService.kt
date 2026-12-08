package com.example.my_personal_app

import android.app.Notification
import android.content.pm.PackageManager
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * Listens for posted system notifications, filters out non-payment messages
 * (KakaoTalk/SNS chats, ads, events, deposits, transfers, balance guides), and
 * forwards valid spending notifications to [BankNotificationBridge].
 */
class BankNotificationListenerService : NotificationListenerService() {

    private var lastSignature: String? = null
    private var lastPostedMillis: Long = 0L

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return

        val senderPackage = sbn.packageName ?: return
        if (senderPackage == packageName) return

        val notification = sbn.notification ?: return
        if ((notification.flags and Notification.FLAG_GROUP_SUMMARY) != 0) return

        val extras = notification.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim()
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim()
        val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()?.trim()

        val bodyParts = listOfNotNull(
            bigText?.takeIf { it.isNotEmpty() } ?: text?.takeIf { it.isNotEmpty() },
            subText?.takeIf { it.isNotEmpty() },
        )
        val body = bodyParts.joinToString(" ").trim()
        if (title.isEmpty() && body.isEmpty()) return

        val appName = resolveAppName(senderPackage)
        val parsed = BankNotificationParser.parse(
            packageName = senderPackage,
            appName = appName,
            title = title,
            body = body,
            receivedAt = sbn.postTime,
        ) ?: return

        val now = System.currentTimeMillis()
        val signature = "$senderPackage|$title|$body|${parsed.amount}"
        if (signature == lastSignature && (now - lastPostedMillis) < DEDUP_WINDOW_MS) {
            return
        }
        lastSignature = signature
        lastPostedMillis = now

        val payload = mapOf<String, Any>(
            "packageName" to senderPackage,
            "appName" to appName,
            "title" to title,
            "body" to body,
            "receivedAt" to sbn.postTime,
        )

        BankNotificationBridge.enqueueOrDispatch(applicationContext, payload)
    }

    private fun resolveAppName(senderPackage: String): String {
        return try {
            val appInfo = packageManager.getApplicationInfo(senderPackage, 0)
            packageManager.getApplicationLabel(appInfo).toString()
        } catch (_: PackageManager.NameNotFoundException) {
            ""
        }
    }

    companion object {
        private const val DEDUP_WINDOW_MS = 5_000L
    }
}
