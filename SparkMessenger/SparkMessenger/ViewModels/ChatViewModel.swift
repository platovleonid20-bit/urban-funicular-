import Foundation
import SwiftUI
import Combine

@MainActor
class ChatListViewModel: ObservableObject {
    @Published var chats: [Chat] = []

    func loadChats() {
        chats = makeMockChats()
    }

    private func makeMockChats() -> [Chat] {
        let names = [
            ("Alex Johnson", true, 3),
            ("Maria S.", false, 0),
            ("Dev Team", false, 12),
            ("Команда Design", false, 1),
            ("Bob Williams", true, 0),
            ("Мама", false, 5),
            ("Иван Петров", true, 0)
        ]

        return names.enumerated().map { i, info in
            let (name, isOnline, unread) = info
            let isGroup = name.contains("Team") || name.contains("Команда")
            let user = User(
                id: UUID(), username: name.lowercased().replacingOccurrences(of: " ", with: "_"),
                displayName: name, avatarURL: nil, bio: "", phoneNumber: "",
                isOnline: isOnline, lastSeen: Date(), sparkBalance: 0, isPremium: i == 0,
                premiumExpiry: nil, publicKey: "", privacySettings: .default
            )
            let lastMsg = Message(
                chatId: UUID(), senderId: UUID(),
                content: .text(["Привет! Как дела?", "Окей, договорились", "Посмотрите задачу", "Файлы отправил ✉️"][i % 4]),
                timestamp: Date().addingTimeInterval(Double(-i) * 900)
            )
            return Chat(
                id: UUID(),
                type: isGroup ? .group(name: name, avatarURL: nil) : .direct(user: user),
                members: [UUID(), UUID()],
                admins: isGroup ? [UUID()] : [],
                lastMessage: lastMsg,
                unreadCount: unread,
                isMuted: i == 3,
                isPinned: i == 0,
                theme: .default,
                encryptionEnabled: true,
                createdAt: Date().addingTimeInterval(-86400 * Double(i + 1)),
                updatedAt: Date().addingTimeInterval(Double(-i) * 900)
            )
        }
    }
}

@MainActor
class ChatViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var isTyping = false

    let chat: Chat
    let currentUserId = UUID()
    private var cancellables = Set<AnyCancellable>()

    init(chat: Chat) {
        self.chat = chat
        loadMessages()
    }

    func loadMessages() {
        let sampleTexts: [MessageContent] = [
            .text("Привет! 👋"),
            .text("Как дела?"),
            .text("Всё отлично, спасибо!"),
            .text("Слушай, видел новые стикеры в магазине?"),
            .text("Да, купил пак «Neon Cats» — просто огонь! 🔥"),
            .sticker(packId: "sp_vibes", stickerId: "s_2", isAnimated: false),
            .text("Кстати, Jarvis подсказал мне пару крутых быстрых ответов"),
            .voiceNote(url: "", duration: 12.5, waveform: (0..<20).map { _ in Float.random(in: 0.1...1.0) }),
            .text("Понял, сегодня отправлю тебе файл"),
        ]

        messages = sampleTexts.enumerated().map { i, content in
            Message(
                chatId: chat.id,
                senderId: i % 3 == 0 ? currentUserId : UUID(),
                content: content,
                timestamp: Date().addingTimeInterval(Double(i - sampleTexts.count) * 120),
                status: i % 3 == 0 ? .read : .delivered,
                isEncrypted: true
            )
        }
    }

    func sendMessage(_ text: String, replyTo: Message? = nil) {
        let encrypted = EncryptionService.shared.encrypt(text)
        let message = Message(
            chatId: chat.id,
            senderId: currentUserId,
            content: .text(text),
            status: .sending,
            replyTo: replyTo?.id,
            isEncrypted: !encrypted.isEmpty
        )
        messages.append(message)
        simulateDelivery(messageId: message.id)
        simulateResponse()
    }

    func sendSticker(_ sticker: Sticker) {
        let message = Message(
            chatId: chat.id,
            senderId: currentUserId,
            content: .sticker(packId: sticker.packId, stickerId: sticker.id, isAnimated: sticker.isAnimated),
            status: .sent
        )
        messages.append(message)
    }

    func addReaction(_ emoji: String, to message: Message) {
        guard let idx = messages.firstIndex(where: { $0.id == message.id }) else { return }
        let reaction = MessageReaction(emoji: emoji, userId: currentUserId, timestamp: Date())
        messages[idx].reactions.append(reaction)
    }

    func applyTheme(_ theme: ChatTheme) {}

    func markAsRead() {
        for i in messages.indices {
            if messages[i].senderId != currentUserId && messages[i].status != .read {
                messages[i].status = .read
            }
        }
    }

    private func simulateDelivery(messageId: UUID) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self, let idx = self.messages.firstIndex(where: { $0.id == messageId }) else { return }
            self.messages[idx].status = .delivered
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self, let idx = self.messages.firstIndex(where: { $0.id == messageId }) else { return }
            self.messages[idx].status = .read
        }
    }

    private func simulateResponse() {
        isTyping = true
        let delay = Double.random(in: 1.5...3.5)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self else { return }
            self.isTyping = false
            let responses: [String] = [
                "Понял! 👍",
                "Окей, сделаю",
                "Отлично!",
                "Хорошо, договорились ✅",
                "Спасибо!",
                "Принял 🎉"
            ]
            let reply = Message(
                chatId: self.chat.id,
                senderId: UUID(),
                content: .text(responses.randomElement()!),
                status: .delivered
            )
            self.messages.append(reply)
        }
    }
}
