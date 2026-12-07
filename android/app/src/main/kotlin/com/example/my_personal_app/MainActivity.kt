package com.example.my_personal_app

import android.content.ComponentName
import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isNotificationAccessEnabled" -> {
                    result.success(isNotificationServiceEnabled())
                }

                "openNotificationAccessSettings" -> {
                    val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(intent)
                    result.success(true)
                }

                "consumePendingNotifications" -> {
                    result.success(BankNotificationBridge.consumePending(applicationContext))
                }

                else -> result.notImplemented()
            }
        }

        EventChannel(messenger, EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    BankNotificationBridge.eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    BankNotificationBridge.eventSink = null
                }
            },
        )
    }

    private fun isNotificationServiceEnabled(): Boolean {
        val enabledListeners = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners",
        ) ?: return false

        val expectedComponent = ComponentName(
            this,
            BankNotificationListenerService::class.java,
        ).flattenToString()

        return enabledListeners
            .split(':')
            .any { it.equals(expectedComponent, ignoreCase = true) || it.startsWith("$packageName/") }
    }

    companion object {
        private const val METHOD_CHANNEL = "com.example.my_personal_app/bank_notifications"
        private const val EVENT_CHANNEL = "com.example.my_personal_app/bank_notifications_stream"
    }
}
