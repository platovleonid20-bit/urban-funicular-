package com.sparkmessenger.jarvis.skills

import com.sparkmessenger.jarvis.JarvisSkill
import com.sparkmessenger.jarvis.LinkSafetyService
import com.sparkmessenger.jarvis.SkillContext
import com.sparkmessenger.jarvis.SkillOutput

/**
 * link.safety (F27) — проверка ссылок и сообщений на фишинг.
 */
class LinkSafetySkill : JarvisSkill {
    override val id = "link.safety"
    override val title = "Проверка ссылок"
    override val icon = "🔗"
    override val summary = "проверяет ссылки на фишинг («проверь ссылку …», «это безопасно?»)"
    override val keywords = listOf(
        "проверь ссылку", "проверь сайт", "проверь сообщение", "безопасно ли", "безопасна ли",
        "это фишинг", "фишинг", "мошенническ", "подозрительн", "не переходить"
    )

    override fun matchScore(input: String): Double {
        val lower = input.lowercase()
        val hasLink = LinkSafetyService.extractLinks(input).isNotEmpty()
        var hits = 0
        for (k in keywords) if (lower.contains(k)) hits++
        if (hits == 0 && !hasLink) return 0.0
        return minOf(1.0, hits * 0.45 + if (hasLink) 0.45 else 0.0)
    }

    override fun execute(input: String, context: SkillContext): SkillOutput {
        val verdicts = LinkSafetyService.analyze(input)

        if (verdicts.isEmpty()) {
            return SkillOutput(
                text = "В этом сообщении ссылок не вижу. Пришли ссылку или текст — например: «Проверь ссылку bit.ly/xyz».",
                suggestions = listOf("Проверь ссылку bit.ly/xyz", "Проверь https://apple.com")
            )
        }

        val lines = verdicts.joinToString("\n") { v ->
            val icon = if (v.isSafe) "✅" else "⚠️"
            "$icon ${v.url} — ${v.reason}"
        }
        val anyUnsafe = verdicts.any { !it.isSafe }
        val text = if (anyUnsafe) {
            "Обнаружена подозрительная ссылка:\n$lines\n\nНе переходи по ней и не вводи данные."
        } else {
            "Ссылки безопасны:\n$lines"
        }
        return SkillOutput(text = text, suggestions = listOf("Проверить ещё", "Что ты умеешь?"))
    }
}
