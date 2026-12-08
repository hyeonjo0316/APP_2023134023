package com.example.my_personal_app

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.drawable.Icon
import android.os.Build
import android.provider.Settings
import java.text.NumberFormat
import java.util.Locale
import java.util.concurrent.atomic.AtomicInteger

/**
 * Shows either a centered native overlay dialog (when overlay permission is
 * granted) or a high-importance Heads-up Notification with quick actions.
 */
object BankNotificationPopupManager {
    private const val CHANNEL_ID = "bank_expense_confirm_channel"
    private const val CHANNEL_NAME = "은행 결제 지출 확인"
    private const val CHANNEL_DESCRIPTION = "은행 결제 알림 감지 시 필수/낭비 지출 여부를 묻는 팝업 알림"

    private val notificationIdGenerator = AtomicInteger(1001)

    fun canDrawOverlays(context: Context): Boolean {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            Settings.canDrawOverlays(context)
    }

    fun hasPostNotificationsPermission(context: Context): Boolean {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
    }

    fun formatWon(amount: Int): String {
        val formatted = NumberFormat.getNumberInstance(Locale.KOREA).format(amount)
        return "${formatted}원"
    }

    fun showExpensePopupOrNotification(
        context: Context,
        expense: ParsedBankExpenseData,
    ) {
        val appContext = context.applicationContext
        val notificationId = notificationIdGenerator.getAndIncrement()

        if (canDrawOverlays(appContext)) {
            val started = tryStartPopupActivity(appContext, expense, notificationId)
            if (started) return
        }

        showHeadsUpNotification(appContext, expense, notificationId)
    }

    private fun tryStartPopupActivity(
        context: Context,
        expense: ParsedBankExpenseData,
        notificationId: Int,
    ): Boolean {
        return try {
            val intent = createPopupIntent(
                context = context,
                expense = expense,
                notificationId = notificationId,
                preselectedType = null,
            ).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP,
                )
            }
            context.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun showHeadsUpNotification(
        context: Context,
        expense: ParsedBankExpenseData,
        notificationId: Int,
    ) {
        if (!hasPostNotificationsPermission(context)) return

        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
            as? NotificationManager ?: return
        ensureNotificationChannel(manager)

        val formattedAmount = formatWon(expense.amount)
        val bankPrefix = if (expense.bankName.isEmpty()) {
            "은행 결제"
        } else {
            expense.bankName
        }

        val openPopupIntent = createPopupIntent(
            context = context,
            expense = expense,
            notificationId = notificationId,
            preselectedType = null,
        ).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val contentPendingIntent = PendingIntent.getActivity(
            context,
            notificationId * 10,
            openPopupIntent,
            pendingIntentFlags(),
        )

        val essentialIntent = Intent(context, BankExpenseActionReceiver::class.java).apply {
            action = BankExpenseActionReceiver.ACTION_SAVE_ESSENTIAL
            putExtra(BankExpenseActionReceiver.EXTRA_NOTIFICATION_ID, notificationId)
            putExtra(BankExpenseActionReceiver.EXTRA_AMOUNT, expense.amount)
            putExtra(BankExpenseActionReceiver.EXTRA_MEMO, expense.memo)
            putExtra(BankExpenseActionReceiver.EXTRA_SPENT_AT, expense.receivedAt)
        }
        val essentialPendingIntent = PendingIntent.getBroadcast(
            context,
            notificationId * 10 + 1,
            essentialIntent,
            pendingIntentFlags(),
        )

        val wastedPopupIntent = createPopupIntent(
            context = context,
            expense = expense,
            notificationId = notificationId,
            preselectedType = "wasted",
        ).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val wastedPendingIntent = PendingIntent.getActivity(
            context,
            notificationId * 10 + 2,
            wastedPopupIntent,
            pendingIntentFlags(),
        )

        val dismissIntent = Intent(context, BankExpenseActionReceiver::class.java).apply {
            action = BankExpenseActionReceiver.ACTION_DISMISS
            putExtra(BankExpenseActionReceiver.EXTRA_NOTIFICATION_ID, notificationId)
        }
        val dismissPendingIntent = PendingIntent.getBroadcast(
            context,
            notificationId * 10 + 3,
            dismissIntent,
            pendingIntentFlags(),
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
                .setPriority(Notification.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_ALL)
        }

        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("$bankPrefix $formattedAmount 결제 감지")
            .setContentText("${expense.memo} · 필수/낭비 지출을 선택하세요")
            .setStyle(
                Notification.BigTextStyle()
                    .bigText("${expense.memo}\n${expense.rawText}"),
            )
            .setCategory(Notification.CATEGORY_MESSAGE)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setContentIntent(contentPendingIntent)
            .addAction(buildAction("필수 지출", essentialPendingIntent))
            .addAction(buildAction("낭비 지출", wastedPendingIntent))
            .addAction(buildAction("무시", dismissPendingIntent))
            .build()

        try {
            manager.notify(notificationId, notification)
        } catch (_: SecurityException) {
            // Ignored if notification permission was revoked right before notify.
        }
    }

    private fun ensureNotificationChannel(manager: NotificationManager) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return

        val channel = NotificationChannel(
            CHANNEL_ID,
            CHANNEL_NAME,
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = CHANNEL_DESCRIPTION
            enableVibration(true)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        manager.createNotificationChannel(channel)
    }

    private fun pendingIntentFlags(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
    }

    private fun buildAction(
        title: String,
        pendingIntent: PendingIntent,
    ): Notification.Action {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Notification.Action.Builder(null as Icon?, title, pendingIntent).build()
        } else {
            @Suppress("DEPRECATION")
            Notification.Action.Builder(0, title, pendingIntent).build()
        }
    }

    private fun createPopupIntent(
        context: Context,
        expense: ParsedBankExpenseData,
        notificationId: Int,
        preselectedType: String?,
    ): Intent {
        return Intent(context, BankExpensePopupActivity::class.java).apply {
            putExtra(BankExpensePopupActivity.EXTRA_NOTIFICATION_ID, notificationId)
            putExtra(BankExpensePopupActivity.EXTRA_AMOUNT, expense.amount)
            putExtra(BankExpensePopupActivity.EXTRA_MEMO, expense.memo)
            putExtra(BankExpensePopupActivity.EXTRA_BANK_NAME, expense.bankName)
            putExtra(BankExpensePopupActivity.EXTRA_RAW_TEXT, expense.rawText)
            putExtra(BankExpensePopupActivity.EXTRA_SPENT_AT, expense.receivedAt)
            if (preselectedType != null) {
                putExtra(BankExpensePopupActivity.EXTRA_PRESELECT_TYPE, preselectedType)
            }
        }
    }
}
