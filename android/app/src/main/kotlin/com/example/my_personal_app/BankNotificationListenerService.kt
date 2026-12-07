package com.example.my_personal_app

import android.app.Notification
import android.content.pm.PackageManager
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * Listens for posted system notifications from banking/payment apps and forwards
 * candidate transaction payloads to [BankNotificationBridge].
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

        val combined = "$title $body".trim()
        if (!isCandidateTransaction(senderPackage, combined)) return

        val now = System.currentTimeMillis()
        val signature = "$senderPackage|$title|$body"
        if (signature == lastSignature && (now - lastPostedMillis) < DEDUP_WINDOW_MS) {
            return
        }
        lastSignature = signature
        lastPostedMillis = now

        val payload = mapOf<String, Any>(
            "packageName" to senderPackage,
            "appName" to resolveAppName(senderPackage),
            "title" to title,
            "body" to body,
            "receivedAt" to sbn.postTime,
        )

        BankNotificationBridge.enqueueOrDispatch(applicationContext, payload)
    }

    private fun isCandidateTransaction(senderPackage: String, combinedText: String): Boolean {
        val hasWonAmount = AMOUNT_REGEX.containsMatchIn(combinedText)
        if (!hasWonAmount) return false

        if (KNOWN_FINANCE_PACKAGES.contains(senderPackage)) {
            return true
        }

        return FINANCE_KEYWORD_REGEX.containsMatchIn(combinedText)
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

        private val AMOUNT_REGEX = Regex("""[\d,]+\s*원""")
        private val FINANCE_KEYWORD_REGEX = Regex(
            """(출금|결제|승인|이체|사용|체크|카드|은행|페이|계좌)""",
        )

        private val KNOWN_FINANCE_PACKAGES = setOf(
            "com.kakaobank.channel", // 카카오뱅크
            "viva.republica.toss", // 토스
            "com.kbstar.kbbank", // KB스타뱅킹
            "com.kbcard.cxh.appcard", // KB Pay
            "com.shinhan.sbanking", // 신한 SOL뱅크
            "com.shcard.smartpay", // 신한 SOL페이
            "com.wooribank.smart.npib", // 우리WON뱅킹
            "com.hanabank.ebk.channel.android.hananbank", // 하나원큐
            "nh.smart.banking", // NH스마트뱅킹
            "nh.smart.nhallonepay", // NH올원뱅크
            "com.ibk.android.ionebank", // i-ONE Bank
            "com.samsung.android.spay", // 삼성페이
            "kr.co.samsungcard.mpocket", // 삼성카드
            "com.hyundaicard.appcard", // 현대카드
            "com.lcacApp", // 롯데카드 디지로카
            "com.nhn.android.search", // 네이버페이 알림 포함 가능
            "com.kakao.talk", // 카카오톡(카카오페이 알림 등)
        )
    }
}
