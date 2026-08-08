import Foundation

/// Реестр скиллов: знает все навыки агента и выбирает подходящий под запрос.
/// Это офлайн-аналог function calling: вместо LLM-инференса — эвристика по триггерам.
@MainActor
final class SkillRegistry {
    let skills: [JarvisSkill]

    init(skills: [JarvisSkill]) {
        self.skills = skills
    }

    /// Набор скиллов из Jarvis-Master-Prompt.md + этап 1 расширения (F02, F11, F27).
    /// Порядок важен: при равном score побеждает скилл, стоящий раньше (специфичные — в начале списка).
    static func makeDefault() -> SkillRegistry {
        SkillRegistry(skills: [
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
        ])
    }

    /// Ключ вкл/выкл скилла в UserDefaults (экран «Скиллы Jarvis», F33).
    private static let enabledKeyPrefix = "jarvis.skill.enabled."

    /// Включён ли скилл (по умолчанию — да).
    static func isEnabled(_ id: String) -> Bool {
        let key = enabledKeyPrefix + id
        if UserDefaults.standard.object(forKey: key) == nil { return true }
        return UserDefaults.standard.bool(forKey: key)
    }

    static func setEnabled(_ id: String, _ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: enabledKeyPrefix + id)
    }

    /// Все скиллы (для списка возможностей и UI).
    var allSkills: [JarvisSkill] { skills }

    /// Лучший скилл под запрос: score >= 0.45, при равенстве — первый в списке.
    /// Отключённые на экране «Скиллы» не участвуют.
    func bestSkill(for input: String) -> JarvisSkill? {
        var best: (skill: JarvisSkill, score: Double)?
        for skill in skills where Self.isEnabled(skill.id) {
            let score = skill.matchScore(for: input)
            if score >= 0.45, best == nil || score > best!.score {
                best = (skill, score)
            }
        }
        return best?.skill
    }
}
