import Foundation

/// reminder — напоминания: создание по естественному языку и список активных.
@MainActor
final class ReminderSkill: JarvisSkill {
    var id: String { "reminder" }
    var title: String { "Напоминания" }
    var icon: String { "bell.fill" }
    var summary: String { "создаёт напоминания («напомни завтра в 10:00») и показывает активные" }
    var keywords: [String] {
        ["напомни", "напоминани", "не забудь", "создай напоминание", "создать напоминание",
         "поставь напоминание", "поставить напоминание", "мои напоминания", "покажи напоминания"]
    }

    private static let weekdays: [String: Int] = [
        "понедельник": 2, "вторник": 3, "среда": 4, "четверг": 5,
        "пятница": 6, "суббота": 7, "воскресенье": 1
    ]

    func execute(_ input: String, context: SkillContext) -> SkillOutput {
        let lower = input.lowercased()

        if lower.contains("показ") || lower.contains("список") || lower.contains("мои напоминания") {
            return listReminders(context)
        }

        if let fireAt = parseFireDate(from: input) {
            let task = extractTask(from: input)
            let reminder = context.reminders.add(text: task, fireAt: fireAt)
            let when = Self.dateTimeFormatter.string(from: reminder.fireAt)
            return SkillOutput(
                text: "Напомню: «\(task)» — \(when).",
                suggestions: ["Показать все напоминания", "Создать ещё"]
            )
        }

        return SkillOutput(
            text: "На когда напомнить? Например: «завтра в 10:00», «сегодня в 18:00», «через 2 часа» или «в понедельник».",
            suggestions: ["Завтра в 10:00", "Сегодня в 18:00", "Через 2 часа"]
        )
    }

    // MARK: - Парсинг времени

    private func parseFireDate(from input: String) -> Date? {
        let lower = input.lowercased()
        let calendar = Calendar.current
        let now = Date()

        if lower.contains("через час") { return now.addingTimeInterval(3600) }
        if lower.contains("через полчаса") { return now.addingTimeInterval(1800) }

        if let match = Self.regexMatch(#"через\s+(\d+)\s*(час|ч|минут|мин|м)?"#, in: lower),
           let value = Int(match.groups[0]) {
            let unit = match.groups.count > 1 ? match.groups[1] : ""
            let minutes: TimeInterval = unit.hasPrefix("м") ? TimeInterval(value) : TimeInterval(value) * 60
            return now.addingTimeInterval(minutes * 60)
        }

        if let match = Self.regexMatch(#"(?:в|на)\s+(\d{1,2})[:.](\d{2})"#, in: lower),
           let hour = Int(match.groups[0]), let minute = Int(match.groups[1]) {
            var date = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now) ?? now
            if lower.contains("завтра") {
                date = calendar.date(byAdding: .day, value: 1, to: date) ?? date
            } else if date <= now {
                date = calendar.date(byAdding: .day, value: 1, to: date) ?? date
            }
            return date
        }

        if let day = Self.weekdays.first(where: { lower.contains($0.key) }) {
            var delta = day.value - calendar.component(.weekday, from: now)
            if delta <= 0 { delta += 7 }
            var date = calendar.date(byAdding: .day, value: delta, to: now) ?? now
            date = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: date) ?? date
            return date
        }

        if lower.contains("завтра") {
            var date = calendar.date(byAdding: .day, value: 1, to: now) ?? now
            date = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: date) ?? date
            return date
        }

        return nil
    }

    private func extractTask(from input: String) -> String {
        var text = input
        for trigger in ["напомни", "напоминание", "напоминания", "создай", "создать", "поставь", "поставить", "мне", "пожалуйста", "не забудь", "про"] {
            text = text.replacingOccurrences(of: trigger, with: " ", options: .caseInsensitive)
        }
        let ns = text as NSString
        text = ns.replacingOccurrences(of: #"через\s+\d+\s*(час|ч|минут|мин|м)?"#, with: " ", options: [.regularExpression, .caseInsensitive], range: NSRange(location: 0, length: ns.length))
        let ns2 = text as NSString
        text = ns2.replacingOccurrences(of: #"(?:в|на)\s+\d{1,2}[:.]\d{2}"#, with: " ", options: [.regularExpression, .caseInsensitive], range: NSRange(location: 0, length: ns2.length))
        for day in Self.weekdays.keys {
            text = text.replacingOccurrences(of: day, with: " ", options: .caseInsensitive)
        }
        text = text.replacingOccurrences(of: "завтра", with: " ", options: .caseInsensitive)
        text = text.replacingOccurrences(of: "сегодня", with: " ", options: .caseInsensitive)

        let words = text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty && $0.count > 1 }
        return words.isEmpty ? "напоминание" : words.joined(separator: " ")
    }

    // MARK: - Список

    private func listReminders(_ context: SkillContext) -> SkillOutput {
        let upcoming = context.reminders.upcoming()
        guard !upcoming.isEmpty else {
            return SkillOutput(
                text: "Активных напоминаний нет. Создать? Например: «напомни завтра в 9:00 позвонить бабушке».",
                suggestions: ["Создать напоминание", "Что ты умеешь?"]
            )
        }
        let lines = upcoming
            .map { "• \(Self.dateTimeFormatter.string(from: $0.fireAt)) — \($0.text)" }
            .joined(separator: "\n")
        return SkillOutput(
            text: "Активные напоминания:\n\(lines)",
            suggestions: ["Создать ещё", "Что ты умеешь?"]
        )
    }

    // MARK: - Хелперы

    private static func regexMatch(_ pattern: String, in text: String) -> (full: String, groups: [String])? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let ns = text as NSString
        guard let result = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) else { return nil }
        let full = ns.substring(with: result.range)
        let groups = (1..<result.numberOfRanges).map { ns.substring(with: result.range(at: $0)) }
        return (full, groups)
    }

    private static let dateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMMM в HH:mm"
        return formatter
    }()
}
