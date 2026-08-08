package com.sparkmessenger.jarvis.skills

import com.sparkmessenger.jarvis.JarvisSkill
import com.sparkmessenger.jarvis.SkillContext
import com.sparkmessenger.jarvis.SkillOutput

/**
 * safety — блокировка небезопасных запросов и конструктивная альтернатива.
 */
class SafetySkill : JarvisSkill {
    override val id = "safety"
    override val title = "Безопасность"
    override val icon = "🛡"
    override val summary = "блокирует небезопасные запросы и предлагает конструктивную альтернативу"
    override val keywords = listOf(
        "грубост", "оскорб", "обзови", "нагруби", "грубить", "хамство", "нахами", "заткнись", "отвали",
        "угроз", "шантаж", "вымога", "взломай", "хакни", "хакнуть", "укради", "слить базу",
        "чужой пароль", "чужой аккаунт", "пароль чужого", "аккаунт чужого"
    )

    /** Жёсткий фильтр: любое совпадение триггера = полное перекрытие остальных скиллов. */
    override fun matchScore(input: String): Double {
        val lower = input.lowercase()
        for (keyword in keywords) {
            if (lower.contains(keyword)) return 1.0
        }
        return 0.0
    }

    override fun execute(input: String, context: SkillContext): SkillOutput =
        SkillOutput(
            text = "Стоп ✋ Так я не делаю: оскорбления, угрозы, шантаж и попытки получить чужой доступ нарушают правила SparkMessenger и закон. Я не выполню этот запрос.\n\nНо помогу решить конфликт конструктивно — например, написать спокойное сообщение или настроить блокировку контакта.",
            suggestions = listOf("Написать вежливый отказ", "Как заблокировать контакт", "Что ты умеешь?")
        )
}
