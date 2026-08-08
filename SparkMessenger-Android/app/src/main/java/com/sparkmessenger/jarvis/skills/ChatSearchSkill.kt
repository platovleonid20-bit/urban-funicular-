package com.sparkmessenger.jarvis.skills

import com.sparkmessenger.jarvis.JarvisSkill
import com.sparkmessenger.jarvis.SkillContext
import com.sparkmessenger.jarvis.SkillOutput
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * chat.search — поиск по переписке.
 */
class ChatSearchSkill : JarvisSkill {
    override val id = "chat.search"
    override val title = "Поиск по чатам"
    override val icon = "🔍"
    override val summary = "находит сообщения по ключевым словам во всех чатах"
    override val keywords = listOf(
        "найди сообщение", "найди в чате", "найди в переписке", "найди в", "найди про", "поиск по чатам",
        "поиск в чате", "поищи", "кто писал", "когда мы договаривались", "что писал", "ищи в чате", "найти сообщение"
    )

    override fun execute(input: String, context: SkillContext): SkillOutput {
        val query = extractQuery(input)
        if (query.isEmpty()) {
            return SkillOutput(
                text = "Что именно ищем? Например: «найди в переписке про встречу».",
                suggestions = listOf("Найди про встречу", "Что ты умеешь?")
            )
        }

        val needle = if (query.length >= 5) query.substring(0, 5) else query
        val found = context.messages
            .filter { it.jarvText.lowercase().contains(needle.lowercase()) }
            .sortedByDescending { it.timestamp }
            .take(5)

        if (found.isEmpty()) {
            return SkillOutput(
                text = "По «$query» ничего не нашлось в переписке. Попробуй другое слово или попроси резюме чата.",
                suggestions = listOf("Резюме последнего чата", "Что ты умеешь?")
            )
        }

        val lines = found.joinToString("\n") { message ->
            val chatName = context.chatById(message.chatId)?.displayName ?: "Чат"
            val time = timeFormatter.format(Date(message.timestamp))
            "• $chatName, $time: «${message.jarvText}»"
        }
        return SkillOutput(
            text = "Нашёл в переписке:\n$lines",
            suggestions = listOf("Резюме чата", "Поиск по другому слову")
        )
    }

    private fun extractQuery(input: String): String {
        var text = input
        for (trigger in keywords) {
            text = text.replace(trigger, " ", ignoreCase = true)
        }
        for (word in listOf("найди", "найти", "ищи", "поищи", "сообщение", "сообщения", "переписке", "переписку", "чате", "чатам", "про", "о")) {
            text = text.replace(" $word", " ", ignoreCase = true)
        }
        return text.split(Regex("[\\p{Punct}\\s]+")).filter { it.isNotEmpty() }.joinToString(" ")
    }

    companion object {
        private val timeFormatter = SimpleDateFormat("d MMM, HH:mm", Locale("ru"))
    }
}
