package com.sparkmessenger.jarvis

import android.content.Context
import org.json.JSONArray
import java.util.UUID

data class JarvisReminder(
    val id: UUID = UUID.randomUUID(),
    val text: String,
    val fireAt: Long,
    val createdAt: Long = System.currentTimeMillis()
)

/**
 * Хранилище напоминаний: в памяти + SharedPreferences (переживает перезапуск).
 */
class JarvisReminderStore(context: Context) {

    private val prefs = context.getSharedPreferences("jarvis", Context.MODE_PRIVATE)
    private val storageKey = "jarvis.reminders"
    private var reminders: MutableList<JarvisReminder> = mutableListOf()

    init {
        load()
    }

    fun add(text: String, fireAt: Long): JarvisReminder {
        val reminder = JarvisReminder(text = text, fireAt = fireAt)
        reminders.add(reminder)
        save()
        return reminder
    }

    /** Ближайшие активные напоминания. */
    fun upcoming(limit: Int = 5): List<JarvisReminder> =
        reminders.filter { it.fireAt > System.currentTimeMillis() }
            .sortedBy { it.fireAt }
            .take(limit)

    private fun save() {
        val arr = JSONArray()
        reminders.forEach { r ->
            arr.put(
                org.json.JSONObject()
                    .put("id", r.id.toString())
                    .put("text", r.text)
                    .put("fireAt", r.fireAt)
                    .put("createdAt", r.createdAt)
            )
        }
        prefs.edit().putString(storageKey, arr.toString()).apply()
    }

    private fun load() {
        val raw = prefs.getString(storageKey, null) ?: return
        try {
            val arr = JSONArray(raw)
            reminders = (0 until arr.length()).map { i ->
                val o = arr.getJSONObject(i)
                JarvisReminder(
                    id = UUID.fromString(o.getString("id")),
                    text = o.getString("text"),
                    fireAt = o.getLong("fireAt"),
                    createdAt = o.optLong("createdAt", System.currentTimeMillis())
                )
            }.toMutableList()
        } catch (_: Exception) {
            reminders = mutableListOf()
        }
    }
}
