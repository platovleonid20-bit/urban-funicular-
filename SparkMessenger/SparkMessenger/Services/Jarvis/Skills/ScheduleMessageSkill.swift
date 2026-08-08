import Foundation

/// schedule.message (F11) — отложенная отправка: «отправь маме в 19:00 приду к 8».
@MainActor
final class ScheduleMessageSkill: JarvisSkill {
    var id: String { "schedule.message" }
    var title: String { "Отложенная отправка" }
    var icon: String { "clock.arrow.circlepath" }
    var summary: String { "планирует отправку сообщения («отправь маме в 19:00 приду к 8»)" }
    var keywords: [String] {
        ["отправь", "отправить", "отложи отправку", "запланируй отправку", "напомни отправить",
         "напиши завтра", "пошли завтра", "отправь сообщение", "что запланировано"]
    }

    func execute(_ input: String, context: SkillContext) -> SkillOutput {
        let lower = input.lowercased()

        // Список запланированного
        if lower.contains("что запланировано") || lower.contains("список отложен") || lower.contains("запланированн") {
            return listScheduled(context)
        }

        // Отмена
        if lower.contains("отмен") && (lower.contains("отправ") || lower.contains("последн") || lower.contains("сообщени")) {
            if let cancelled = context.scheduler.cancelNearest() {
                return SkillOutput(
                    text: "Отменил отправку «\(cancelled.text)» в \(cancelled.chatName).",
                    suggestions: ["Что запланировано?", "Отправить новое сообщение"]
                )
            }
            return SkillOutput(text: "Запланированных сообщений нет — отменять нечего.", suggestions: ["Что запланировано?"])
        }

        // Парсинг: время
        guard let sendAt = parseSendDate(from: input) else {
            return SkillOutput(
                text: "Когда отправить? Например: «в 19:00», «завтра в 10:00», «через 2 часа».",
                suggestions: ["В 19:00", "Завтра в 10:00", "Через 2 часа"]
            )
        }

        // Парсинг: чат
        guard let chat = findChat(in: input, context: context) else {
            let when = Self.timeFormatter.string(from: sendAt)
            return SkillOutput(
                text: "В какой чат отправить в \(when)? Скажи, например: «отправь маме в 19:00 приду к 8».",
                suggestions: context.chats.prefix(3).map { "Отправить в «\($0.displayName)»" }
            )
        }

        // Парсинг: текст сообщения
        guard let messageText = extractMessageText(from: input), !messageText.isEmpty else {
            return SkillOutput(
                text: "Что написать в «\(chat.displayName)»? Например: «отправь маме в 19:00 приду к 8».",
                suggestions: ["Приду к 8", "Позвони мне"]
            )
        }

        let item = context.scheduler.schedule(chatID: chat.id, chatName: chat.displayName, text: messageText, sendAt: sendAt)
        let when = Self.dateTimeFormatter.string(from: item.sendAt)
        return SkillOutput(
            text: "Запланировал: «\(messageText)» → \(chat.displayName) в \(when). Отменю по команде «отмени последнее».",
            suggestions: ["Отменить последнее", "Что запланировано?"]
        )
    }

    // MARK: - Список

    private func listScheduled(_ context: SkillContext) -> SkillOutput {
        let items = context.scheduler.pending()
        guard !items.isEmpty else {
            return SkillOutput(text: "Запланированных отправок нет.", suggestions: ["Отправить сообщение позже"])
        }
        let lines = items.map { "• «\($0.text)» → \($0.chatName), \(Self.dateTimeFormatter.string(from: $0.sendAt))" }.joined(separator: "\n")
        return SkillOutput(text: "Запланировано:\n\(lines)", suggestions: ["Отменить последнее", "Отправить новое сообщение"])
    }

    // MARK: - Парсинг

    private func findChat(in input: String, context: SkillContext) -> Chat? {
        let lower = input.lowercased()
        for chat in context.chats {
            let name = chat.displayName.lowercased()
            if lower.contains(name) {
                return chat
            }
        }
        return nil
    }

    private func extractMessageText(from input: String) -> String? {
        // В кавычках: «…», "…"
        for pattern in [#"«([^»]+)»"#, #""([^"]+)""#] {
            if let match = Self.regexMatch(pattern, in: input), let text = match.groups.first {
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { return trimmed }
            }
        }
        // После «сообщение:» / «напиши:»
        for marker in ["сообщение:", "напиши:"] {
            if let range = input.range(of: marker, options: .caseInsensitive) {
                let text = String(input[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty { return text }
            }
        }
        return nil
    }

    private func parseSendDate(from input: String) -> Date? {
        let lower = input.lowercased()
        let now = Date()
        let calendar = Calendar.current

        // «через N минут/часов/дней»
        if let match = Self.regexMatch(#"через\s+(\d+)\s*(мин|минут|час|часов|день|дней)"#, in: lower),
           let amount = Int(match.groups[0]) {
            let unit = match.groups[1]
            let seconds: TimeInterval
            switch unit {
            case "мин", "минут": seconds = TimeInterval(amount * 60)
            case "час", "часов": seconds = TimeInterval(amount * 3600)
            default: seconds = TimeInterval(amount * 86400)
            }
            return now.addingTimeInterval(seconds)
        }

        // «завтра в HH:MM»
        if let match = Self.regexMatch(#"завтра\s+в\s+(\d{1,2}):(\d{2})"#, in: lower),
           let hour = Int(match.groups[0]), let minute = Int(match.groups[1]) {
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now.addingTimeInterval(86400))
        }

        // «сегодня в HH:MM» / «в HH:MM»
        if let match = Self.regexMatch(#"(?:сегодня\s+)?в\s+(\d{1,2}):(\d{2})"#, in: lower),
           let hour = Int(match.groups[0]), let minute = Int(match.groups[1]) {
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now)
        }

        // «завтра» / «сегодня» без времени — 9:00
        if lower.contains("завтра") {
            return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: now.addingTimeInterval(86400))
        }
        if lower.contains("сегодня") {
            return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: now)
        }
        return nil
    }

    private static func regexMatch(_ pattern: String, in text: String) -> (full: String, groups: [String])? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let ns = text as NSString
        guard let result = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) else { return nil }
        let full = ns.substring(with: result.range)
        let groups = (1..<result.numberOfRanges).map { ns.substring(with: result.range(at: $0)) }
        return (full, groups)
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let dateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMMM в HH:mm"
        return formatter
    }()
}
