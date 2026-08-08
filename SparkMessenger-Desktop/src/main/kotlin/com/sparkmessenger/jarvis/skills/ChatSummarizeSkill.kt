package com.sparkmessenger.jarvis.skills

import com.sparkmessenger.jarvis.JarvisSkill
import com.sparkmessenger.jarvis.SkillContext
import com.sparkmessenger.jarvis.SkillOutput
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * chat.summarize — краткое резюме диалога.
 */
class ChatSummarizeSkill : JarvisSkill {
    override val id = "chat.summarize"
    override val title = "Резюме чата"
    override val icon = "📄"
    override val summary = "кратко пересказывает, о чём чат и что осталось открытым"
    override val keywords = listOf(
        "о чём", "о чем", "резюме", "резюмир", "кратко", "суть", "итог", "выжимк", "перескаж", "что обсуждали", "нерешён"
    )

    private val stopwords = setOf(
        "и", "в", "на", "с", "не", "что", "как", "по", "мы", "вы", "ты", "он", "она", "они", "это", "ну", "да", "нет",
        "у", "к", "о", "об", "за", "из", "для", "все", "ещё", "еще", "уже", "был", "была", "были", "будет", "когда",
        "где", "потом", "сейчас", "сегодня", "завтра", "тоже", "очень", "так", "вот", "там", "тут", "мой", "моя",
        "мне", "меня", "тебя", "тебе", "нас", "вас", "привет", "ок", "ладно", "надо", "нужно"
    )

    override fun execute(input: String, context: SkillContext): SkillOutput {
        val chat = targetChat(input, context) ?: return SkillOutput(
            text = "Не нашёл чатов для анализа.",
            suggestions = listOf("Что ты умеешь?")
        )

        val messages = context.messagesIn(chat)
        if (messages.isEmpty()) {
            return SkillOutput(
                text = "В чате «${chat.displayName}» пока нет сообщений, которые я могу проанализировать.",
                suggestions = listOf("Резюме другого чата", "Что ты умеешь?")
            )
        }

        // Топ-темы по частоте слов (без стоп-слов).
        val counts = mutableMapOf<String, Int>()
        for (message in messages) {
            for (word in message.jarvText.lowercase().split(Regex("\\W+"))) {
                if (word.length < 4 || stopwords.contains(word)) continue
                counts[word] = (counts[word] ?: 0) + 1
            }
        }
        val topics = counts.entries.sortedByDescending { it.value }.take(3)
        val topicsLine = if (topics.isEmpty()) "не выделяются" else topics.joinToString(", ") { it.key }

        // Открытые вопросы: предложения с «?».
        val questions = messages.map { it.jarvText }.filter { it.contains("?") }.take(3)
        val questionsLine = if (questions.isEmpty()) {
            "Открытых вопросов нет"
        } else {
            "Открытые вопросы: " + questions.joinToString(" | ")
        }

        val first = Date(messages.first().timestamp)
        val last = Date(messages.last().timestamp)
        val period = dayFormatter.format(first) + " — " + dayFormatter.format(last)

        return SkillOutput(
            text = "Чат «${chat.displayName}», ${messages.size} сообщений за $period.\n\nГлавные темы: $topicsLine.\n\n$questionsLine\n\nПоследнее сообщение: «${messages.last().jarvText}»",
            suggestions = listOf("Резюме другого чата", "Поиск по чатам")
        )
    }

    private fun targetChat(input: String, context: SkillContext): com.sparkmessenger.models.Chat? {
        val lower = input.lowercase()
        for (name in listOf("аня", "мама", "команда", "новости")) {
            if (lower.contains(name)) {
                val found = context.chatNamed(name)
                if (found != null) return found
            }
        }
        return context.mostRecentChat()
    }

    companion object {
        private val dayFormatter = SimpleDateFormat("d MMM", Locale("ru"))
    }
}
