package com.sparkmessenger.jarvis

/**
 * Результат выполнения одного скилла: текст ответа + подсказки-чипы.
 */
data class SkillOutput(
    val text: String,
    val suggestions: List<String> = emptyList()
)

/**
 * Готовый ответ агента после цикла Analyze → Plan → Act → Verify → Respond.
 */
data class JarvisResponse(
    val text: String,
    val suggestions: List<String> = emptyList(),
    val skillID: String
)

/**
 * Изменение, ожидающее подтверждения пользователя (выставляет скилл, применяет агент).
 */
class PendingConfirmation(
    val summary: String,
    val apply: () -> Unit
)

/**
 * Скилл агента по шаблону «триггер → вход → выход» из Jarvis-Master-Prompt.md.
 */
interface JarvisSkill {
    val id: String
    val title: String
    val icon: String
    val summary: String
    val keywords: List<String>

    /** 0...1 — насколько запрос соответствует скиллу. */
    fun matchScore(input: String): Double {
        val lower = input.lowercase()
        var hits = 0
        for (keyword in keywords) {
            if (lower.contains(keyword)) hits += 1
        }
        return if (hits == 0) 0.0 else minOf(1.0, hits * 0.45)
    }

    /** Выполнить скилл: вход — запрос пользователя, выход — текст и подсказки. */
    fun execute(input: String, context: SkillContext): SkillOutput
}

/**
 * Базовая эвристика реализована в интерфейсе JarvisSkill.matchScore:
 * одно совпадение триггера → 0.45, каждое следующее +0.45 (макс. 1).
 */
