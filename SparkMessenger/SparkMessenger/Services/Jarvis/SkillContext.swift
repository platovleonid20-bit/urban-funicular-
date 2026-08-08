import Foundation

/// Живое состояние агента: данные приложения и настройки, с которыми работают скиллы.
@MainActor
final class SkillContext {
    var user: User
    var chats: [Chat]
    var messages: [Message]
    let reminders: JarvisReminderStore
    /// Долговременная память (F02): факты о пользователе + счётчики скиллов.
    let memory: JarvisMemoryStore
    /// Очередь отложенной отправки (F11).
    let scheduler: MessageScheduler

    /// Изменение, ожидающее подтверждения пользователя.
    var pendingConfirmation: PendingConfirmation?

    init(
        user: User = .preview,
        chats: [Chat] = JarvisSampleData.chats,
        messages: [Message] = JarvisSampleData.messages,
        reminders: JarvisReminderStore = JarvisReminderStore(),
        memory: JarvisMemoryStore = JarvisMemoryStore(),
        scheduler: MessageScheduler = MessageScheduler()
    ) {
        self.user = user
        self.chats = chats
        self.messages = messages
        self.reminders = reminders
        self.memory = memory
        self.scheduler = scheduler
    }

    func chat(by id: UUID) -> Chat? {
        chats.first { $0.id == id }
    }

    func chat(named name: String) -> Chat? {
        let lower = name.lowercased()
        return chats.first { $0.displayName.lowercased().contains(lower) }
            ?? chats.first { lower.contains($0.displayName.lowercased()) }
    }

    func messages(in chat: Chat) -> [Message] {
        messages
            .filter { $0.chatId == chat.id }
            .sorted { $0.timestamp < $1.timestamp }
    }

    /// Чат с самым свежим обсуждением — кандидат для резюме по умолчанию.
    func mostRecentChat() -> Chat? {
        chats.max { $0.updatedAt < $1.updatedAt }
    }
}

extension Message {
    /// Текстовое представление сообщения для поиска и резюме.
    var jarvText: String {
        switch content {
        case .text(let text): return text
        case .image(_, let caption): return caption ?? "Фото"
        case .video: return "Видео"
        case .audio: return "Аудио"
        case .document(_, let name, _): return "Документ: \(name)"
        case .sticker: return "Стикер"
        case .voiceNote: return "Голосовое сообщение"
        case .location: return "Геолокация"
        case .contact(let name, _): return "Контакт: \(name)"
        case .systemEvent(let text): return text
        }
    }
}
