package com.sparkmessenger.jarvis

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID

data class MemoryFact(
    val id: UUID = UUID.randomUUID(),
    val text: String,
    val createdAt: Long = System.currentTimeMillis(),
    val source: String = "пользователь"
)

/**
 * Долговременная память Jarvis (F02): факты о пользователе + счётчики вызовов скиллов.
 * Хранение — JSON в SharedPreferences (локально, без облака).
 */
class JarvisMemoryStore(context: Context) {

    private val prefs = context.getSharedPreferences("jarvis", Context.MODE_PRIVATE)

    private var facts: MutableList<MemoryFact> = mutableListOf()
    private var usageCounts: MutableMap<String, Int> = mutableMapOf()

    init {
        load()
    }

    // MARK: - Факты

    /** Сохранить факт. Возвращает сохранённый факт (с ID и датой). */
    fun remember(text: String, source: String = "пользователь"): MemoryFact {
        val trimmed = text.trim()
        val fact = MemoryFact(text = trimmed, source = source)
        if (trimmed.isEmpty()) return fact
        // Не дублировать одинаковые факты.
        if (facts.any { it.text.lowercase() == trimmed.lowercase() }) {
            return facts.first { it.text.lowercase() == trimmed.lowercase() }
        }
        facts.add(fact)
        save()
        return fact
    }

    /** Удалить факты, содержащие target. Возвращает число удалённых. */
    fun forget(target: String): Int {
        val lower = target.lowercase()
        val before = facts.size
        facts.removeAll { it.text.lowercase().contains(lower) }
        if (facts.size != before) save()
        return before - facts.size
    }

    /** Поиск фактов по подстроке (без стоп-слов). */
    fun searchFacts(query: String): List<MemoryFact> {
        val stopwords = setOf("мой", "моя", "моё", "мое", "мои", "у", "меня", "зовут", "я", "что", "как", "обо", "про")
        val words = query.lowercase()
            .split(Regex("\\W+"))
            .filter { it.isNotEmpty() && !stopwords.contains(it) }
        return facts.filter { fact ->
            val lower = fact.text.lowercase()
            words.any { lower.contains(it) } || lower.contains(query.lowercase())
        }
    }

    fun allFacts(): List<MemoryFact> = facts.toList()

    // MARK: - Счётчики скиллов (F33)

    fun recordUsage(skillID: String) {
        usageCounts[skillID] = (usageCounts[skillID] ?: 0) + 1
        save()
    }

    fun usageCountFor(skillID: String): Int = usageCounts[skillID] ?: 0

    fun allUsage(): Map<String, Int> = usageCounts.toMap()

    fun clearFacts() {
        facts.clear()
        save()
    }

    // MARK: - Персистентность

    private fun save() {
        prefs.edit()
            .putString("jarvis.memory.facts", JSONArray().apply {
                facts.forEach { f ->
                    put(JSONObject()
                        .put("id", f.id.toString())
                        .put("text", f.text)
                        .put("createdAt", f.createdAt)
                        .put("source", f.source))
                }
            }.toString())
            .putString("jarvis.memory.usage", JSONObject(usageCounts as Map<String, Int>).toString())
            .apply()
    }

    private fun load() {
        try {
            prefs.getString("jarvis.memory.facts", null)?.let { raw ->
                val arr = JSONArray(raw)
                facts = (0 until arr.length()).map { i ->
                    val o = arr.getJSONObject(i)
                    MemoryFact(
                        id = UUID.fromString(o.getString("id")),
                        text = o.getString("text"),
                        createdAt = o.optLong("createdAt", System.currentTimeMillis()),
                        source = o.optString("source", "пользователь")
                    )
                }.toMutableList()
            }
            prefs.getString("jarvis.memory.usage", null)?.let { raw ->
                val o = JSONObject(raw)
                usageCounts = o.keys().asSequence().associateWith { o.getInt(it) }.toMutableMap()
            }
        } catch (_: Exception) {
            facts = mutableListOf()
            usageCounts = mutableMapOf()
        }
    }
}
