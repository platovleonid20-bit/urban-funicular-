package com.sparkmessenger.jarvis

import android.content.Context
import com.sparkmessenger.jarvis.skills.*

/**
 * Реестр скиллов: знает все навыки агента и выбирает подходящий под запрос.
 * Это офлайн-аналог function calling: вместо LLM-инференса — эвристика по триггерам.
 */
class SkillRegistry(
    val skills: List<JarvisSkill>
) {
    companion object {
        /** Ключ вкл/выкл скилла (экран «Скиллы Jarvis», F33). */
        private const val enabledKeyPrefix = "jarvis.skill.enabled."

        /** Набор скиллов из Jarvis-Master-Prompt.md + этап 1 расширения (F02, F11, F27).
         *  Порядок важен: при равном score побеждает скилл, стоящий раньше (специфичные — в начале). */
        fun makeDefault(context: Context): SkillRegistry = SkillRegistry(
            listOf(
                SafetySkill(),
                MemorySkill(),
                ScheduleMessageSkill(),
                LinkSafetySkill(),
                ChatSearchSkill(),
                ChatSummarizeSkill(),
                MessageDraftSkill(),
                TranslateSkill(),
                ReminderSkill(),
                StickerSuggestSkill(),
                PrivacySettingsSkill(),
                PlannerSkill(),
                AssistantSkill()
            )
        )

        fun isEnabled(context: Context, id: String): Boolean {
            val key = enabledKeyPrefix + id
            val prefs = context.getSharedPreferences("jarvis", Context.MODE_PRIVATE)
            if (!prefs.contains(key)) return true
            return prefs.getBoolean(key, true)
        }

        fun setEnabled(context: Context, id: String, enabled: Boolean) {
            context.getSharedPreferences("jarvis", Context.MODE_PRIVATE)
                .edit().putBoolean(enabledKeyPrefix + id, enabled).apply()
        }
    }

    val allSkills: List<JarvisSkill> get() = skills

    /** Лучший скилл под запрос: score >= 0.45, при равенстве — первый в списке. */
    fun bestSkill(input: String): JarvisSkill? {
        var best: Pair<JarvisSkill, Double>? = null
        for (skill in skills) {
            val score = skill.matchScore(input)
            if (score >= 0.45 && (best == null || score > best!!.second)) {
                best = skill to score
            }
        }
        return best?.first
    }
}
