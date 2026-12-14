package com.example.my_personal_app

import android.Manifest
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private var pendingNotificationPermissionResult: MethodChannel.Result? = null

    override fun onResume() {
        super.onResume()
        BankNotificationBridge.isAppInForeground = true
    }

    override fun onPause() {
        BankNotificationBridge.isAppInForeground = false
        super.onPause()
    }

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

                "isOverlayPermissionGranted" -> {
                    result.success(BankNotificationPopupManager.canDrawOverlays(applicationContext))
                }

                "openOverlayPermissionSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName"),
                        ).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } else {
                        result.success(true)
                    }
                }

                "isPostNotificationsGranted" -> {
                    result.success(
                        BankNotificationPopupManager.hasPostNotificationsPermission(
                            applicationContext,
                        ),
                    )
                }

                "requestPostNotificationsPermission" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                        BankNotificationPopupManager.hasPostNotificationsPermission(
                            applicationContext,
                        )
                    ) {
                        result.success(true)
                    } else if (pendingNotificationPermissionResult != null) {
                        result.success(false)
                    } else {
                        pendingNotificationPermissionResult = result
                        requestPermissions(
                            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                            REQUEST_POST_NOTIFICATIONS,
                        )
                    }
                }

                "consumePendingNotifications" -> {
                    result.success(BankNotificationBridge.consumePending(applicationContext))
                }

                "consumeConfirmedExpenses" -> {
                    result.success(
                        BankNotificationBridge.consumeConfirmedExpenses(applicationContext),
                    )
                }

                "syncWastedCount" -> {
                    val count = (call.arguments as? Number)?.toInt() ?: 0
                    BankNotificationBridge.setBaseWastedCount(applicationContext, count)
                    result.success(true)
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

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_POST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotificationPermissionResult?.success(granted)
            pendingNotificationPermissionResult = null
        }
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
        private const val REQUEST_POST_NOTIFICATIONS = 4001
    }
}
