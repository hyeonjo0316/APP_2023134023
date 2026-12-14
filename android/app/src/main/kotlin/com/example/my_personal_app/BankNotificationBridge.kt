package com.example.my_personal_app

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel
import org.json.JSONArray
import org.json.JSONObject

/**
 * Coordinates bank notification delivery between [BankNotificationListenerService],
 * native background popups/storage, and Flutter's [EventChannel] / [MethodChannel].
 */
object BankNotificationBridge {
    private const val PREFS_NAME = "bank_notification_queue"
    private const val KEY_PENDING = "pending_events"

    private const val CONFIRMED_PREFS_NAME = "bank_confirmed_expenses"
    private const val KEY_CONFIRMED = "confirmed_events"
    private const val KEY_BASE_WASTED_COUNT = "base_wasted_count"
    private const val MAX_QUEUE_SIZE = 100

    private val mainHandler = Handler(Looper.getMainLooper())
    private val queueLock = Any()
    private val confirmedLock = Any()

    @Volatile
    var eventSink: EventChannel.EventSink? = null

    @Volatile
    var isAppInForeground: Boolean = false

    fun enqueueOrDispatch(context: Context, payload: Map<String, Any>) {
        val appContext = context.applicationContext
        val sink = eventSink
        if (isAppInForeground && sink != null) {
            mainHandler.post {
                val activeSink = eventSink
                if (isAppInForeground && activeSink != null) {
                    activeSink.success(payload)
                } else {
                    handleBackgroundPayload(appContext, payload)
                }
            }
            return
        }
        handleBackgroundPayload(appContext, payload)
    }

    private fun handleBackgroundPayload(context: Context, payload: Map<String, Any>) {
        val packageName = (payload["packageName"] as? String).orEmpty().trim()
        val appName = (payload["appName"] as? String).orEmpty().trim()
        val title = (payload["title"] as? String).orEmpty().trim()
        val body = (payload["body"] as? String).orEmpty().trim()
        val receivedAt = (payload["receivedAt"] as? Number)?.toLong()
            ?: System.currentTimeMillis()

        val parsed = BankNotificationParser.parse(
            packageName = packageName,
            appName = appName,
            title = title,
            body = body,
            receivedAt = receivedAt,
        ) ?: return

        BankNotificationPopupManager.showExpensePopupOrNotification(context, parsed)
    }

    fun setBaseWastedCount(context: Context, count: Int) {
        synchronized(confirmedLock) {
            val prefs = context.applicationContext.getSharedPreferences(
                CONFIRMED_PREFS_NAME,
                Context.MODE_PRIVATE,
            )
            prefs.edit().putInt(KEY_BASE_WASTED_COUNT, count.coerceAtLeast(0)).apply()
        }
    }

    /**
     * Saves a confirmed expense natively and returns the resulting cumulative
     * wasted expense count (Flutter base count + pending native wasted items).
     */
    fun saveConfirmedExpense(
        context: Context,
        amount: Int,
        memo: String,
        type: String,
        spentAtMillis: Long,
        pleaMemo: String,
    ): Int {
        if (amount <= 0) return 0
        val normalizedType = if (type == "wasted") "wasted" else "essential"

        synchronized(confirmedLock) {
            val prefs = context.applicationContext.getSharedPreferences(
                CONFIRMED_PREFS_NAME,
                Context.MODE_PRIVATE,
            )
            val existingRaw = prefs.getString(KEY_CONFIRMED, "[]") ?: "[]"
            val jsonArray = try {
                JSONArray(existingRaw)
            } catch (_: Exception) {
                JSONArray()
            }

            val obj = JSONObject().apply {
                put("amount", amount)
                put("memo", memo.trim())
                put("type", normalizedType)
                put("spentAt", spentAtMillis)
                put("pleaMemo", pleaMemo.trim())
            }
            jsonArray.put(obj)

            val trimmed = trimJsonArray(jsonArray)
            prefs.edit().putString(KEY_CONFIRMED, trimmed.toString()).commit()

            if (normalizedType != "wasted") return 0

            val baseWastedCount = prefs.getInt(KEY_BASE_WASTED_COUNT, 0).coerceAtLeast(0)
            var pendingWastedCount = 0
            for (i in 0 until trimmed.length()) {
                val item = trimmed.optJSONObject(i) ?: continue
                if (item.optString("type", "") == "wasted") {
                    pendingWastedCount++
                }
            }
            return baseWastedCount + pendingWastedCount
        }
    }

    fun consumeConfirmedExpenses(context: Context): List<Map<String, Any>> {
        synchronized(confirmedLock) {
            val prefs = context.applicationContext.getSharedPreferences(
                CONFIRMED_PREFS_NAME,
                Context.MODE_PRIVATE,
            )
            val raw = prefs.getString(KEY_CONFIRMED, null) ?: return emptyList()
            prefs.edit().remove(KEY_CONFIRMED).commit()

            return try {
                val jsonArray = JSONArray(raw)
                val items = ArrayList<Map<String, Any>>(jsonArray.length())
                for (i in 0 until jsonArray.length()) {
                    val obj = jsonArray.optJSONObject(i) ?: continue
                    val amount = obj.optInt("amount", 0)
                    if (amount <= 0) continue
                    items.add(
                        mapOf(
                            "amount" to amount,
                            "memo" to obj.optString("memo", ""),
                            "type" to obj.optString("type", "essential"),
                            "spentAt" to obj.optLong("spentAt", System.currentTimeMillis()),
                            "pleaMemo" to obj.optString("pleaMemo", ""),
                        ),
                    )
                }
                items
            } catch (_: Exception) {
                emptyList()
            }
        }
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

    private fun trimJsonArray(jsonArray: JSONArray): JSONArray {
        if (jsonArray.length() <= MAX_QUEUE_SIZE) return jsonArray
        val startIndex = jsonArray.length() - MAX_QUEUE_SIZE
        return JSONArray().apply {
            for (i in startIndex until jsonArray.length()) {
                put(jsonArray.get(i))
            }
        }
    }
}
