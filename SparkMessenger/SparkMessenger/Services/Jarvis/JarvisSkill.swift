import Foundation

/// Результат выполнения одного скилла: текст ответа + подсказки-чипы.
struct SkillOutput {
    let text: String
    let suggestions: [String]
}

/// Готовый ответ агента после цикла Analyze → Plan → Act → Verify → Respond.
struct JarvisResponse {
    let text: String
    let suggestions: [String]
    let skillID: String
}

/// Изменение, ожидающее подтверждения пользователя (выставляет скилл, применяет агент).
struct PendingConfirmation {
    let summary: String
    let apply: () -> Void
}

/// Скилл агента по шаблону «триггер → вход → выход» из Jarvis-Master-Prompt.md.
@MainActor
protocol JarvisSkill {
    /// Уникальный id вида "chat.search".
    var id: String { get }
    /// Человекочитаемое название.
    var title: String { get }
    /// SF Symbol для UI.
    var icon: String { get }
    /// Одна строка описания для списка возможностей.
    var summary: String { get }
    /// Слова-триггеры, по которым реестр понимает намерение.
    var keywords: [String] { get }

    /// 0...1 — насколько запрос соответствует скиллу.
    func matchScore(for input: String) -> Double

    /// Выполнить скилл: вход — запрос пользователя, выход — текст и подсказки.
    func execute(_ input: String, context: SkillContext) -> SkillOutput
}

@MainActor
extension JarvisSkill {
    /// Базовая эвристика: одно совпадение триггера → 0.45, каждое следующее +0.45 (макс. 1).
    func matchScore(for input: String) -> Double {
        let lower = input.lowercased()
        var hits = 0
        for keyword in keywords where lower.contains(keyword) {
            hits += 1
        }
        return hits == 0 ? 0 : min(1.0, Double(hits) * 0.45)
    }
}
