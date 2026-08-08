import Foundation

/// memory (F02) — долговременная память: запоминает факты и отвечает на вопросы о прошлом.
@MainActor
final class MemorySkill: JarvisSkill {
    var id: String { "memory" }
    var title: String { "Память" }
    var icon: String { "brain.head.profile" }
    var summary: String { "запоминает факты о тебе («запомни: …») и отвечает на вопросы о прошлом" }
    var keywords: [String] {
        ["запомни", "запомнить", "запоминай", "что ты помнишь", "что ты знаешь обо мне",
         "как меня зовут", "как зовут", "забудь", "вспомни", "помнишь"]
    }

    func execute(_ input: String, context: SkillContext) -> SkillOutput {
        let lower = input.lowercased()

        // Запоминание
        if lower.contains("запомни") || lower.contains("запомнить") || lower.contains("запоминай") {
            let fact = extractFact(from: input)
            guard !fact.isEmpty else {
                return SkillOutput(
                    text: "Что запомнить? Скажи, например: «Запомни: мою маму зовут Таня».",
                    suggestions: ["Запомни: мой любимый цвет — синий", "Запомни: у меня день рождения 12 марта"]
                )
            }
            let saved = context.memory.remember(fact)
            return SkillOutput(
                text: "🧠 Запомнил: «\(saved.text)».",
                suggestions: ["Что ты обо мне знаешь?", "Запомни ещё факт"]
            )
        }

        // Забывание
        if lower.contains("забудь") {
            let target = extractForgetTarget(from: input)
            let removed = context.memory.forget(matching: target)
            if removed > 0 {
                return SkillOutput(text: "Удалил из памяти \(removed) факт(ов).", suggestions: ["Что ты обо мне знаешь?"])
            }
            return SkillOutput(text: "Не нашёл такого факта в памяти.", suggestions: ["Что ты обо мне знаешь?"])
        }

        // Обзор памяти
        if lower.contains("что ты знаешь") || lower.contains("что ты помнишь") || lower.contains("помнишь") || lower.contains("вспомни") {
            let facts = context.memory.allFacts()
            guard !facts.isEmpty else {
                return SkillOutput(
                    text: "Пока не запомнил ничего. Скажи: «Запомни: …», и я сохраню это.",
                    suggestions: ["Запомни: мою маму зовут Таня", "Запомни: мой любимый цвет — синий"]
                )
            }
            let lines = facts.map { "• \($0.text)" }.joined(separator: "\n")
            return SkillOutput(text: "Вот что я знаю о тебе:\n\(lines)", suggestions: ["Удалить что-то из памяти", "Запомни ещё факт"])
        }

        // Ответ из памяти
        let hits = context.memory.recall(query: input)
        if hits.isEmpty {
            return SkillOutput(
                text: "Пока не знаю ответа на это. Могу запомнить, если скажешь: «Запомни: …».",
                suggestions: ["Запомни: мою маму зовут Таня", "Что ты обо мне знаешь?"]
            )
        }
        let lines = hits.map { "• \($0.text) (запомнил \(Self.dateFormatter.string(from: $0.createdAt)))" }.joined(separator: "\n")
        return SkillOutput(text: "Вот что я помню:\n\(lines)", suggestions: ["Что ты обо мне знаешь?", "Забудь это"])
    }

    // MARK: - Хелперы

    /// Извлекает факт из «запомни, что …» / «запомни: …» / «запомни …».
    private func extractFact(from input: String) -> String {
        var text = input
        for marker in ["запомни, что", "запомни что", "запомни:", "запомни", "запоминай", "запомнить", "нужно запомнить", "прошу запомнить"] {
            if let range = text.range(of: marker, options: .caseInsensitive) {
                text = String(text[range.upperBound...])
                break
            }
        }
        return text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: ":,."))
    }

    private func extractForgetTarget(from input: String) -> String {
        var text = input
        for marker in ["забудь про", "забудь о", "забудь", "удали из памяти"] {
            if let range = text.range(of: marker, options: .caseInsensitive) {
                text = String(text[range.upperBound...])
                break
            }
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMMM"
        return formatter
    }()
}
