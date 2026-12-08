package com.example.my_personal_app

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.widget.Toast

/**
 * Handles quick action buttons tapped directly from the Heads-up Notification
 * without opening the Flutter UI.
 */
class BankExpenseActionReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context?, intent: Intent?) {
        if (context == null || intent == null) return

        val notificationId = intent.getIntExtra(EXTRA_NOTIFICATION_ID, -1)
        if (notificationId != -1) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as? NotificationManager
            manager?.cancel(notificationId)
        }

        when (intent.action) {
            ACTION_SAVE_ESSENTIAL -> {
                val amount = intent.getIntExtra(EXTRA_AMOUNT, 0)
                if (amount <= 0) return

                val memo = intent.getStringExtra(EXTRA_MEMO).orEmpty()
                val spentAt = intent.getLongExtra(EXTRA_SPENT_AT, System.currentTimeMillis())

                BankNotificationBridge.saveConfirmedExpense(
                    context = context,
                    amount = amount,
                    memo = memo,
                    type = "essential",
                    spentAtMillis = spentAt,
                    pleaMemo = "",
                )

                val wonText = BankNotificationPopupManager.formatWon(amount)
                Toast.makeText(
                    context,
                    "필수 지출($wonText)로 저장했습니다.",
                    Toast.LENGTH_SHORT,
                ).show()
            }

            ACTION_DISMISS -> {
                // Notification already cancelled above.
            }
        }
    }

    companion object {
        const val ACTION_SAVE_ESSENTIAL = "com.example.my_personal_app.ACTION_SAVE_ESSENTIAL"
        const val ACTION_DISMISS = "com.example.my_personal_app.ACTION_DISMISS"
        const val EXTRA_NOTIFICATION_ID = "notification_id"
        const val EXTRA_AMOUNT = "amount"
        const val EXTRA_MEMO = "memo"
        const val EXTRA_SPENT_AT = "spent_at"
    }
}
