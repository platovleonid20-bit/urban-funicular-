package com.sparkmessenger.jarvis.skills

import com.sparkmessenger.jarvis.JarvisSkill
import com.sparkmessenger.jarvis.SkillContext
import com.sparkmessenger.jarvis.SkillOutput
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.regex.Pattern

/**
 * schedule.message (F11) — отложенная отправка: «отправь маме в 19:00 приду к 8».
 */
class ScheduleMessageSkill : JarvisSkill {
    override val id = "schedule.message"
    override val title = "Отложенная отправка"
    override val icon = "⏱"
    override val summary = "планирует отправку сообщения («отправь маме в 19:00 приду к 8»)"
    override val keywords = listOf(
        "отправь", "отправить", "отложи отправку", "запланируй отправку", "напомни отправить",
        "напиши завтра", "пошли завтра", "отправь сообщение", "что запланировано"
    )

    override fun execute(input: String, context: SkillContext): SkillOutput {
        val lower = input.lowercase()

        // Список запланированного
        if (lower.contains("что запланировано") || lower.contains("список отложен") || lower.contains("запланированн")) {
            return listScheduled(context)
        }

        // Отмена
        if (lower.contains("отмен") && (lower.contains("отправ") || lower.contains("последн") || lower.contains("сообщени"))) {
            val cancelled = context.scheduler.cancelNearest()
            return if (cancelled != null) {
                SkillOutput(
                    text = "Отменил отправку «${cancelled.text}» в ${cancelled.chatName}.",
                    suggestions = listOf("Что запланировано?", "Отправить новое сообщение")
                )
            } else {
                SkillOutput(text = "Запланированных сообщений нет — отменять нечего.", suggestions = listOf("Что запланировано?"))
            }
        }

        // Парсинг: время
        val sendAt = parseSendDate(input)
        if (sendAt == null) {
            return SkillOutput(
                text = "Когда отправить? Например: «в 19:00», «завтра в 10:00», «через 2 часа».",
                suggestions = listOf("В 19:00", "Завтра в 10:00", "Через 2 часа")
            )
        }

        // Парсинг: чат
        val chat = findChat(input, context)
            ?: return SkillOutput(
                text = "Кому отправить? Назови чат: например, «отправь маме в 19:00 приду к 8».",
                suggestions = listOf("Отправь маме в 19:00", "Что запланировано?")
            )

        // Парсинг: текст сообщения
        val messageText = extractMessage(input, chat.displayName)
        if (messageText.isEmpty()) {
            return SkillOutput(
                text = "Что отправить? Например: «отправь маме в 19:00 приду к 8».",
                suggestions = listOf("Отправь маме в 19:00 приду к 8", "Что запланировано?")
            )
        }

        val item = context.scheduler.schedule(
            chatID = chat.id,
            chatName = chat.displayName,
            text = messageText,
            sendAt = sendAt
        )
        return SkillOutput(
            text = "⏱ Запланировал: «${item.text}» → ${item.chatName} в ${timeFormatter.format(Date(item.sendAt))}.\n\nНапомню перед отправкой.",
            suggestions = listOf("Что запланировано?", "Отправить ещё", "Отменить последнюю отправку")
        )
    }

    private fun listScheduled(context: SkillContext): SkillOutput {
        val pending = context.scheduler.pending()
        if (pending.isEmpty()) {
            return SkillOutput(
                text = "Запланированных отправок нет. Скажи: «отправь маме в 19:00 приду к 8».",
                suggestions = listOf("Отправь маме в 19:00", "Что ты умеешь?")
            )
        }
        val lines = pending.joinToString("\n") { s ->
            "• «${s.text}» → ${s.chatName} в ${timeFormatter.format(Date(s.sendAt))}"
        }
        return SkillOutput(
            text = "Запланированные отправки:\n$lines",
            suggestions = listOf("Отменить последнюю", "Отправить новое сообщение")
        )
    }

    // MARK: - Парсинг

    private fun parseSendDate(input: String): Long? {
        val lower = input.lowercase()
        val now = System.currentTimeMillis()

        // «через N минут/часов/дней»
        regexMatch("""через\s+(\d+)\s*(мин|минут|час|часов|день|дней)""", lower)?.let { m ->
            val amount = m[0].toIntOrNull() ?: 0
            val unit = m[1]
            val millis = when {
                unit == "мин" || unit == "минут" -> amount * 60_000L
                unit == "час" || unit == "часов" -> amount * 3600_000L
                unit == "день" || unit == "дней" -> amount * 86400_000L
                else -> 0L
            }
            if (millis > 0) return now + millis
        }

        // «завтра в HH:MM»
        regexMatch("""завтра\s+в\s+(\d{1,2})[:.](\d{2})""", lower)?.let { m ->
            val hour = m[0].toIntOrNull() ?: return@let
            val minute = m[1].toIntOrNull() ?: return@let
            return calendarAt(dayOffset = 1, hour, minute)
        }

        // «в HH:MM» (сегодня)
        regexMatch("""в\s+(\d{1,2})[:.](\d{2})""", lower)?.let { m ->
            val hour = m[0].toIntOrNull() ?: return@let
            val minute = m[1].toIntOrNull() ?: return@let
            return calendarAt(dayOffset = 0, hour, minute)
        }

        // «завтра» → завтра 9:00
        if (lower.contains("завтра")) {
            return calendarAt(dayOffset = 1, 9, 0)
        }

        return null
    }

    private fun calendarAt(dayOffset: Int, hour: Int, minute: Int): Long {
        val cal = Calendar.getInstance().apply {
            add(Calendar.DAY_OF_MONTH, dayOffset)
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        return cal.timeInMillis
    }

    private fun findChat(input: String, context: SkillContext): com.sparkmessenger.models.Chat? {
        val lower = input.lowercase()
        for (name in listOf("аня", "мама", "команда", "новости")) {
            if (lower.contains(name)) {
                val found = context.chatNamed(name)
                if (found != null) return found
            }
        }
        // fallback: первый чат
        return context.chats.firstOrNull()
    }

    private fun extractMessage(input: String, chatName: String): String {
        var text = input
        for (marker in listOf("отправь", "отправить", "напиши", "пошли", "сообщение")) {
            val idx = text.lowercase().indexOf(marker)
            if (idx >= 0) {
                text = text.substring(idx + marker.length)
                break
            }
        }
        text = text.replace(chatName, " ", ignoreCase = true)
        text = text.replace(Regex("""(?:в|завтра в|сегодня в)\s+\d{1,2}[:.]\d{2}"""), " ")
        text = text.replace(Regex("""через\s+\d+\s*(мин|минут|час|часов|день|дней)"""), " ")
        text = text.replace("завтра", " ", ignoreCase = true)
        text = text.replace("в", " ", ignoreCase = true)
        return text.split(Regex("\\s+")).filter { it.isNotEmpty() }.joinToString(" ")
    }

    companion object {
        private fun regexMatch(pattern: String, text: String): List<String>? {
            val m = Pattern.compile(pattern, Pattern.CASE_INSENSITIVE).matcher(text)
            return if (m.find()) (0..m.groupCount()).map { m.group(it) } else null
        }

        private val timeFormatter = SimpleDateFormat("HH:mm", Locale("ru"))
    }
}
