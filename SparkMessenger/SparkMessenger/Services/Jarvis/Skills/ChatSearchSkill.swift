import Foundation

/// chat.search — поиск по переписке.
@MainActor
final class ChatSearchSkill: JarvisSkill {
    var id: String { "chat.search" }
    var title: String { "Поиск по чатам" }
    var icon: String { "magnifyingglass" }
    var summary: String { "находит сообщения по ключевым словам во всех чатах" }
    var keywords: [String] {
        ["найди сообщение", "найди в чате", "найди в переписке", "найди в", "найди про", "поиск по чатам",
         "поиск в чате", "поищи", "кто писал", "когда мы договаривались", "что писал", "ищи в чате", "найти сообщение"]
    }

    func execute(_ input: String, context: SkillContext) -> SkillOutput {
        let query = extractQuery(from: input)
        guard !query.isEmpty else {
            return SkillOutput(
                text: "Что именно ищем? Например: «найди в переписке про встречу».",
                suggestions: ["Найди про встречу", "Что ты умеешь?"]
            )
        }

        let needle = query.count >= 5 ? String(query.prefix(5)) : query
        let found = context.messages
            .filter { $0.jarvText.lowercased().contains(needle.lowercased()) }
            .sorted { $0.timestamp > $1.timestamp }
            .prefix(5)

        guard !found.isEmpty else {
            return SkillOutput(
                text: "По «\(query)» ничего не нашлось в переписке. Попробуй другое слово или попроси резюме чата.",
                suggestions: ["Резюме последнего чата", "Что ты умеешь?"]
            )
        }

        let lines = found.map { message -> String in
            let chatName = context.chat(by: message.chatId)?.displayName ?? "Чат"
            let time = Self.timeFormatter.string(from: message.timestamp)
            return "• \(chatName), \(time): «\(message.jarvText)»"
        }
        return SkillOutput(
            text: "Нашёл \(found.count) совпадений по «\(query)»:\n" + lines.joined(separator: "\n"),
            suggestions: ["Найти ещё", "Резюме последнего чата"]
        )
    }

    private func extractQuery(from input: String) -> String {
        var text = input
        for trigger in keywords {
            text = text.replacingOccurrences(of: trigger, with: " ", options: .caseInsensitive)
        }
        for word in ["найди", "найти", "ищи", "поищи", "сообщение", "сообщения", "переписке", "переписку", "чате", "чатам", "про", "о"] {
            text = text.replacingOccurrences(of: " \(word)", with: " ", options: .caseInsensitive)
        }
        let words = text
            .components(separatedBy: .punctuationCharacters)
            .joined(separator: " ")
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
        return words.joined(separator: " ")
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMM, HH:mm"
        return formatter
    }()
}
