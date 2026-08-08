package com.sparkmessenger.jarvis.skills

import com.sparkmessenger.jarvis.JarvisSkill
import com.sparkmessenger.jarvis.SkillContext
import com.sparkmessenger.jarvis.SkillOutput

/**
 * memory (F02) — долговременная память: запоминает факты и отвечает на вопросы о прошлом.
 */
class MemorySkill : JarvisSkill {
    override val id = "memory"
    override val title = "Память"
    override val icon = "🧠"
    override val summary = "запоминает факты о тебе («запомни: …») и отвечает на вопросы о прошлом"
    override val keywords = listOf(
        "запомни", "запомнить", "запоминай", "что ты помнишь", "что ты знаешь обо мне",
        "как меня зовут", "как зовут", "забудь", "вспомни", "помнишь"
    )

    override fun matchScore(input: String): Double {
        val lower = input.lowercase()
        var hits = 0
        for (k in keywords) if (lower.contains(k)) hits++
        // «что ты знаешь обо мне» и «забудь» — сильные триггеры
        return if (hits == 0) 0.0 else minOf(1.0, hits * 0.5)
    }

    override fun execute(input: String, context: SkillContext): SkillOutput {
        val lower = input.lowercase()

        // Запоминание
        if (lower.contains("запомни") || lower.contains("запомнить") || lower.contains("запоминай")) {
            val fact = extractFact(input)
            if (fact.isEmpty()) {
                return SkillOutput(
                    text = "Что запомнить? Скажи, например: «Запомни: мою маму зовут Таня».",
                    suggestions = listOf("Запомни: мой любимый цвет — синий", "Запомни: у меня день рождения 12 марта")
                )
            }
            val saved = context.memory.remember(fact)
            return SkillOutput(
                text = "🧠 Запомнил: «${saved.text}».",
                suggestions = listOf("Что ты обо мне знаешь?", "Запомни ещё факт")
            )
        }

        // Забывание
        if (lower.contains("забудь")) {
            val target = extractForgetTarget(input)
            val removed = context.memory.forget(target)
            return if (removed > 0) {
                SkillOutput(text = "Удалил из памяти $removed факт(ов).", suggestions = listOf("Что ты обо мне знаешь?"))
            } else {
                SkillOutput(text = "В памяти ничего похожего не нашёл.", suggestions = listOf("Запомни факт", "Что ты умеешь?"))
            }
        }

        // Вопрос о памяти: «что ты помнишь обо мне?», «как зовут маму?»
        val query = lower.replace("что ты знаешь обо мне", "обо мне")
        val found = context.memory.searchFacts(query)
        return if (found.isNotEmpty()) {
            val lines = found.joinToString("\n") { "• ${it.text}" }
            SkillOutput(text = "Вот что я помню:\n$lines", suggestions = listOf("Запомнить ещё факт", "Забыть факт"))
        } else {
            SkillOutput(
                text = "Пока не запомнил ничего по этому запросу. Скажи «Запомни: …» — сохраню факт.",
                suggestions = listOf("Запомни: мою маму зовут Таня", "Что ты умеешь?")
            )
        }
    }

    private fun extractFact(input: String): String {
        var text = input
        for (marker in listOf("запомни:", "запомни", "запоминай", "запомнить", "не забудь что")) {
            val idx = text.lowercase().indexOf(marker)
            if (idx >= 0) {
                text = text.substring(idx + marker.length)
                break
            }
        }
        return text.trim().trim(':', ',', '.', ' ', '\u00A0')
    }

    private fun extractForgetTarget(input: String): String {
        var text = input
        for (marker in listOf("забудь про", "забудь о", "забудь", "удали из памяти")) {
            val idx = text.lowercase().indexOf(marker)
            if (idx >= 0) {
                text = text.substring(idx + marker.length)
                break
            }
        }
        return text.trim()
    }
}
