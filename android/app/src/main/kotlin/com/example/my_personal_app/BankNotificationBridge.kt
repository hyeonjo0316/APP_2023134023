package com.example.my_personal_app

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel
import org.json.JSONArray
import org.json.JSONObject

/**
 * Coordinates bank notification delivery between [BankNotificationListenerService]
 * and Flutter's [EventChannel] / [MethodChannel].
 */
object BankNotificationBridge {
    private const val PREFS_NAME = "bank_notification_queue"
    private const val KEY_PENDING = "pending_events"
    private const val MAX_QUEUE_SIZE = 50

    private val mainHandler = Handler(Looper.getMainLooper())
    private val queueLock = Any()

    @Volatile
    var eventSink: EventChannel.EventSink? = null

    fun enqueueOrDispatch(context: Context, payload: Map<String, Any>) {
        val sink = eventSink
        if (sink != null) {
            mainHandler.post {
                val activeSink = eventSink
                if (activeSink != null) {
                    activeSink.success(payload)
                } else {
                    persistEvent(context.applicationContext, payload)
                }
            }
            return
        }
        persistEvent(context.applicationContext, payload)
    }

    fun consumePending(context: Context): List<Map<String, Any>> {
        synchronized(queueLock) {
            val prefs = context.applicationContext.getSharedPreferences(
                PREFS_NAME,
                Context.MODE_PRIVATE,
            )
            val raw = prefs.getString(KEY_PENDING, null) ?: return emptyList()
            prefs.edit().remove(KEY_PENDING).apply()

            return try {
                val jsonArray = JSONArray(raw)
                val items = ArrayList<Map<String, Any>>(jsonArray.length())
                for (i in 0 until jsonArray.length()) {
                    val obj = jsonArray.optJSONObject(i) ?: continue
                    items.add(
                        mapOf(
                            "packageName" to obj.optString("packageName", ""),
                            "appName" to obj.optString("appName", ""),
                            "title" to obj.optString("title", ""),
                            "body" to obj.optString("body", ""),
                            "receivedAt" to obj.optLong(
                                "receivedAt",
                                System.currentTimeMillis(),
                            ),
                        ),
                    )
                }
                items
            } catch (_: Exception) {
                emptyList()
            }
        }
    }

    private fun persistEvent(context: Context, payload: Map<String, Any>) {
        synchronized(queueLock) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val existingRaw = prefs.getString(KEY_PENDING, "[]") ?: "[]"
            val jsonArray = try {
                JSONArray(existingRaw)
            } catch (_: Exception) {
                JSONArray()
            }

            val obj = JSONObject().apply {
                put("packageName", payload["packageName"] ?: "")
                put("appName", payload["appName"] ?: "")
                put("title", payload["title"] ?: "")
                put("body", payload["body"] ?: "")
                put("receivedAt", payload["receivedAt"] ?: System.currentTimeMillis())
            }
            jsonArray.put(obj)

            val trimmed = if (jsonArray.length() > MAX_QUEUE_SIZE) {
                val startIndex = jsonArray.length() - MAX_QUEUE_SIZE
                JSONArray().apply {
                    for (i in startIndex until jsonArray.length()) {
                        put(jsonArray.get(i))
                    }
                }
            } else {
                jsonArray
            }

            prefs.edit().putString(KEY_PENDING, trimmed.toString()).apply()
        }
    }
}
