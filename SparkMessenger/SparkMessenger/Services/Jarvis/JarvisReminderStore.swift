import Foundation
import Combine

/// Напоминание, созданное скиллом reminder.
struct JarvisReminder: Identifiable, Codable, Equatable {
    let id: UUID
    let text: String
    let fireAt: Date
    let createdAt: Date
}

/// Хранилище напоминаний: в памяти + UserDefaults (переживает перезапуск).
@MainActor
final class JarvisReminderStore: ObservableObject {
    @Published private(set) var reminders: [JarvisReminder] = []
    private let storageKey = "jarvis.reminders"

    init() {
        load()
    }

    @discardableResult
    func add(text: String, fireAt: Date) -> JarvisReminder {
        let reminder = JarvisReminder(id: UUID(), text: text, fireAt: fireAt, createdAt: Date())
        reminders.append(reminder)
        save()
        return reminder
    }

    /// Ближайшие активные напоминания.
    func upcoming(limit: Int = 5) -> [JarvisReminder] {
        Array(reminders
            .filter { $0.fireAt > Date() }
            .sorted { $0.fireAt < $1.fireAt }
            .prefix(limit))
    }

    private func save() {
        if let data = try? JSONEncoder().encode(reminders) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([JarvisReminder].self, from: data) else { return }
        reminders = saved
    }
}
