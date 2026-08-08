import Foundation

/// chat.summarize — краткое резюме диалога.
@MainActor
final class ChatSummarizeSkill: JarvisSkill {
    var id: String { "chat.summarize" }
    var title: String { "Резюме чата" }
    var icon: String { "text.alignleft" }
    var summary: String { "кратко пересказывает, о чём чат и что осталось открытым" }
    var keywords: [String] {
        ["о чём", "о чем", "резюме", "резюмир", "кратко", "суть", "итог", "выжимк", "перескаж", "что обсуждали", "нерешён"]
    }

    private let stopwords: Set<String> = [
        "и", "в", "на", "с", "не", "что", "как", "по", "мы", "вы", "ты", "он", "она", "они", "это", "ну", "да", "нет",
        "у", "к", "о", "об", "за", "из", "для", "все", "ещё", "еще", "уже", "был", "была", "были", "будет", "когда",
        "где", "потом", "сейчас", "сегодня", "завтра", "тоже", "очень", "так", "вот", "там", "тут", "мой", "моя",
        "мне", "меня", "тебя", "тебе", "нас", "вас", "привет", "ок", "ладно", "надо", "нужно"
    ]

    func execute(_ input: String, context: SkillContext) -> SkillOutput {
        guard let chat = targetChat(from: input, context: context) else {
            return SkillOutput(
                text: "Не нашёл чатов для анализа.",
                suggestions: ["Что ты умеешь?"]
            )
        }

        let messages = context.messages(in: chat)
        guard !messages.isEmpty else {
            return SkillOutput(
                text: "В чате «\(chat.displayName)» пока нет сообщений, которые я могу проанализировать.",
                suggestions: ["Резюме другого чата", "Что ты умеешь?"]
            )
        }

        // Топ-темы по частоте слов (без стоп-слов).
        var counts: [String: Int] = [:]
        for message in messages {
            let words = message.jarvText.lowercased()
                .components(separatedBy: .alphanumerics.inverted)
                .filter { $0.count >= 4 && !stopwords.contains($0) }
            for word in words { counts[word, default: 0] += 1 }
        }
        let topics = counts.sorted { $0.value > $1.value }.prefix(3).map { $0.key }

        // Открытые вопросы.
        let questions = messages.filter { $0.jarvText.contains("?") }

        let first = messages[0].timestamp
        let last = messages[messages.count - 1].timestamp
        let period = "\(Self.dayFormatter.string(from: first)) – \(Self.dayFormatter.string(from: last))"

        let topicsLine = topics.isEmpty
            ? "Выраженных тем нет"
            : topics.map { "«\($0)»" }.joined(separator: ", ")
        let questionsLine = questions.isEmpty
            ? "Открытых вопросов нет."
            : "Открытые вопросы:\n" + questions.prefix(2).map { "• «\($0.jarvText)»" }.joined(separator: "\n")

        return SkillOutput(
            text: "Чат «\(chat.displayName)», \(messages.count) сообщений за \(period).\n\nГлавные темы: \(topicsLine).\n\n\(questionsLine)\n\nПоследнее сообщение: «\(messages[messages.count - 1].jarvText)»",
            suggestions: ["Резюме другого чата", "Поиск по чатам"]
        )
    }

    private func targetChat(from input: String, context: SkillContext) -> Chat? {
        let lower = input.lowercased()
        for name in ["аня", "мама", "команда", "новости"] where lower.contains(name) {
            if let chat = context.chat(named: name) {
                return chat
            }
        }
        return context.mostRecentChat()
    }

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMM"
        return formatter
    }()
}
