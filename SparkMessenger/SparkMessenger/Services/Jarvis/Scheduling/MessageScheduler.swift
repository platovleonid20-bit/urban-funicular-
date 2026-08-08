import Foundation
import UserNotifications

/// Отложенное сообщение (F11).
struct ScheduledMessage: Identifiable, Codable, Equatable {
    let id: UUID
    let chatID: UUID
    let chatName: String
    let text: String
    let sendAt: Date
    let createdAt: Date
}

/// Очередь отложенной отправки (F11): локальное хранилище (UserDefaults)
/// + локальное уведомление в момент отправки.
@MainActor
final class MessageScheduler: ObservableObject {
    @Published private(set) var scheduled: [ScheduledMessage] = []
    private let storageKey = "jarvis.scheduledMessages"
    private let notificationCenter = UNUserNotificationCenter.current()

    init() {
        load()
    }

    /// Запланировать отправку: кладёт в очередь и ставит локальное уведомление.
    @discardableResult
    func schedule(chatID: UUID, chatName: String, text: String, sendAt: Date) -> ScheduledMessage {
        let item = ScheduledMessage(id: UUID(), chatID: chatID, chatName: chatName, text: text, sendAt: sendAt, createdAt: Date())
        scheduled.append(item)
        save()
        scheduleNotification(for: item)
        return item
    }

    /// Отменить отправку по id.
    func cancel(id: UUID) {
        scheduled.removeAll { $0.id == id }
        save()
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }

    /// Отменить самое ближайшее запланированное сообщение.
    @discardableResult
    func cancelNearest() -> ScheduledMessage? {
        guard let nearest = pending().first else { return nil }
        cancel(id: nearest.id)
        return nearest
    }

    /// Активные запланированные сообщения (ближайшие первыми).
    func pending() -> [ScheduledMessage] {
        scheduled
            .filter { $0.sendAt > Date() }
            .sorted { $0.sendAt < $1.sendAt }
    }

    // MARK: - Приватное

    private func scheduleNotification(for item: ScheduledMessage) {
        let content = UNMutableNotificationContent()
        content.title = "Jarvis: пора отправить сообщение"
        content.body = "«\(item.text)» → \(item.chatName)"
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: item.sendAt),
            repeats: false
        )
        let request = UNNotificationRequest(identifier: item.id.uuidString, content: content, trigger: trigger)
        notificationCenter.add(request)
    }

    private func save() {
        if let data = try? JSONEncoder().encode(scheduled) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([ScheduledMessage].self, from: data) else { return }
        scheduled = saved
    }
}
