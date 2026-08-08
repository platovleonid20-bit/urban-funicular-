package com.sparkmessenger.jarvis

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID

data class ScheduledMessage(
    val id: UUID = UUID.randomUUID(),
    val chatID: UUID,
    val chatName: String,
    val text: String,
    val sendAt: Long,
    val createdAt: Long = System.currentTimeMillis()
)

/**
 * Очередь отложенной отправки (F11): локальное хранилище (SharedPreferences).
 * В момент наступления времени сообщение готово к отправке (проверяется приложением).
 */
class MessageScheduler(context: Context) {

    private val prefs = context.getSharedPreferences("jarvis", Context.MODE_PRIVATE)
    private val storageKey = "jarvis.scheduledMessages"

    private var scheduled: MutableList<ScheduledMessage> = mutableListOf()

    init {
        load()
    }

    /** Запланировать отправку: кладёт в очередь. */
    fun schedule(chatID: UUID, chatName: String, text: String, sendAt: Long): ScheduledMessage {
        val item = ScheduledMessage(chatID = chatID, chatName = chatName, text = text, sendAt = sendAt)
        scheduled.add(item)
        save()
        return item
    }

    /** Отменить отправку по id. */
    fun cancel(id: UUID) {
        scheduled.removeAll { it.id == id }
        save()
    }

    /** Отменить самое ближайшее запланированное сообщение. */
    fun cancelNearest(): ScheduledMessage? {
        val nearest = pending().firstOrNull() ?: return null
        cancel(nearest.id)
        return nearest
    }

    /** Активные запланированные сообщения (ближайшие первыми). */
    fun pending(): List<ScheduledMessage> =
        scheduled.filter { it.sendAt > System.currentTimeMillis() }.sortedBy { it.sendAt }

    private fun save() {
        prefs.edit().putString(storageKey, JSONArray().apply {
            scheduled.forEach { s ->
                put(JSONObject()
                    .put("id", s.id.toString())
                    .put("chatID", s.chatID.toString())
                    .put("chatName", s.chatName)
                    .put("text", s.text)
                    .put("sendAt", s.sendAt)
                    .put("createdAt", s.createdAt))
            }
        }.toString()).apply()
    }

    private fun load() {
        try {
            prefs.getString(storageKey, null)?.let { raw ->
                val arr = JSONArray(raw)
                scheduled = (0 until arr.length()).map { i ->
                    val o = arr.getJSONObject(i)
                    ScheduledMessage(
                        id = UUID.fromString(o.getString("id")),
                        chatID = UUID.fromString(o.getString("chatID")),
                        chatName = o.getString("chatName"),
                        text = o.getString("text"),
                        sendAt = o.getLong("sendAt"),
                        createdAt = o.optLong("createdAt", System.currentTimeMillis())
                    )
                }.toMutableList()
            }
        } catch (_: Exception) {
            scheduled = mutableListOf()
        }
    }
}
