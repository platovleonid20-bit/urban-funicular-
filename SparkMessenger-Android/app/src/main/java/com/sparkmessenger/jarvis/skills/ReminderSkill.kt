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
 * reminder — напоминания: создание по естественному языку и список активных.
 */
class ReminderSkill : JarvisSkill {
    override val id = "reminder"
    override val title = "Напоминания"
    override val icon = "⏰"
    override val summary = "создаёт напоминания («напомни завтра в 10:00») и показывает активные"
    override val keywords = listOf(
        "напомни", "напоминани", "не забудь", "создай напоминание", "создать напоминание",
        "поставь напоминание", "поставить напоминание", "мои напоминания", "покажи напоминания"
    )

    private val weekdays = mapOf(
        "понедельник" to Calendar.MONDAY, "вторник" to Calendar.TUESDAY, "среда" to Calendar.WEDNESDAY,
        "четверг" to Calendar.THURSDAY, "пятница" to Calendar.FRIDAY, "суббота" to Calendar.SATURDAY,
        "воскресенье" to Calendar.SUNDAY
    )

    override fun execute(input: String, context: SkillContext): SkillOutput {
        val lower = input.lowercase()

        if (lower.contains("показ") || lower.contains("список") || lower.contains("мои напоминания")) {
            return listReminders(context)
        }

        val fireAt = parseFireDate(input)
        if (fireAt != null) {
            val task = extractTask(input)
            val reminder = context.reminders.add(text = task, fireAt = fireAt)
            val whenText = dateTimeFormatter.format(Date(reminder.fireAt))
            return SkillOutput(
                text = "Напомню: «${reminder.text}» — $whenText.",
                suggestions = listOf("Показать все напоминания", "Создать ещё")
            )
        }

        return SkillOutput(
            text = "На когда напомнить? Например: «завтра в 10:00», «сегодня в 18:00», «через 2 часа» или «в понедельник».",
            suggestions = listOf("Завтра в 10:00", "Сегодня в 18:00", "Через 2 часа")
        )
    }

    private fun listReminders(context: SkillContext): SkillOutput {
        val upcoming = context.reminders.upcoming()
        if (upcoming.isEmpty()) {
            return SkillOutput(
                text = "Активных напоминаний нет. Скажи, например: «Напомни завтра в 10:00 позвонить маме».",
                suggestions = listOf("Напомни завтра в 10:00", "Что ты умеешь?")
            )
        }
        val lines = upcoming.joinToString("\n") { r ->
            "• «${r.text}» — ${dateTimeFormatter.format(Date(r.fireAt))}"
        }
        return SkillOutput(
            text = "Активные напоминания:\n$lines",
            suggestions = listOf("Создать ещё", "Что ты умеешь?")
        )
    }

    // MARK: - Парсинг времени

    private fun parseFireDate(input: String): Long? {
        val lower = input.lowercase()
        val now = System.currentTimeMillis()

        if (lower.contains("через час")) return now + 3600_000L
        if (lower.contains("через полчаса")) return now + 1800_000L

        // «через N минут/часов»
        regexMatch("""через\s+(\d+)\s*(час|ч|минут|мин|м)?""", lower)?.let { m ->
            val amount = m[0].toIntOrNull() ?: 0
            val unit = m.getOrNull(1) ?: ""
            val minutes = when {
                unit == "час" || unit == "ч" -> amount * 60L
                unit == "минут" || unit == "мин" || unit == "м" -> amount.toLong()
                else -> amount * 60L // по умолчанию часы
            }
            if (amount > 0) return now + minutes * 60_000L
        }

        // «завтра в HH:MM»
        regexMatch("""завтра\s+в\s+(\d{1,2})[:.](\d{2})""", lower)?.let { m ->
            val hour = m[0].toIntOrNull() ?: return null
            val minute = m[1].toIntOrNull() ?: return null
            val cal = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_MONTH, 1)
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
            }
            return cal.timeInMillis
        }

        // «сегодня в HH:MM»
        regexMatch("""сегодня\s+в\s+(\d{1,2})[:.](\d{2})""", lower)?.let { m ->
            val hour = m[0].toIntOrNull() ?: return null
            val minute = m[1].toIntOrNull() ?: return null
            val cal = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
            }
            return cal.timeInMillis
        }

        // «в понедельник» и др.
        for ((name, day) in weekdays) {
            if (lower.contains("в $name")) {
                val cal = Calendar.getInstance()
                var delta = (day - cal.get(Calendar.DAY_OF_WEEK) + 7) % 7
                if (delta == 0) delta = 7
                cal.add(Calendar.DAY_OF_MONTH, delta)
                cal.set(Calendar.HOUR_OF_DAY, 9)
                cal.set(Calendar.MINUTE, 0)
                cal.set(Calendar.SECOND, 0)
                return cal.timeInMillis
            }
        }

        // «завтра» → завтра в 9:00
        if (lower.contains("завтра")) {
            val cal = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_MONTH, 1)
                set(Calendar.HOUR_OF_DAY, 9)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
            }
            return cal.timeInMillis
        }

        // «сегодня в 18:00» без «в» перед временем? «сегодня 18:00»
        regexMatch("""сегодня\s+(\d{1,2})[:.](\d{2})""", lower)?.let { m ->
            val hour = m[0].toIntOrNull() ?: return null
            val minute = m[1].toIntOrNull() ?: return null
            val cal = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
            }
            return cal.timeInMillis
        }

        return null
    }

    private fun extractTask(input: String): String {
        var text = input
        for (trigger in listOf("напомни", "напоминание", "напоминания", "создай", "создать", "поставь", "поставить", "мне", "пожалуйста", "не забудь", "про")) {
            text = text.replace(trigger, " ", ignoreCase = true)
        }
        text = text.replace(Regex("""через\s+\d+\s*(час|ч|минут|мин|м)?"""), " ")
        text = text.replace(Regex("""(?:в|на)\s+\d{1,2}[:.]\d{2}"""), " ")
        for (name in listOf("завтра", "сегодня", "послезавтра") + weekdays.keys) {
            text = text.replace(name, " ", ignoreCase = true)
        }
        return text.split(Regex("\\s+")).filter { it.isNotEmpty() }.joinToString(" ")
    }

    companion object {
        private fun regexMatch(pattern: String, text: String): List<String>? {
            val m = Pattern.compile(pattern, Pattern.CASE_INSENSITIVE).matcher(text)
            return if (m.find()) (0..m.groupCount()).map { m.group(it) } else null
        }

        private val dateTimeFormatter = SimpleDateFormat("d MMMM в HH:mm", Locale("ru"))
    }
}
