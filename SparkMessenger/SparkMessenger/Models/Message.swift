import Foundation

struct Message: Identifiable, Codable, Equatable {
    let id: UUID
    let chatId: UUID
    let senderId: UUID
    var content: MessageContent
    let timestamp: Date
    var status: MessageStatus
    var replyTo: UUID?
    var isEncrypted: Bool
    var reactions: [MessageReaction]
    var isEdited: Bool
    var editedAt: Date?

    init(
        id: UUID = UUID(),
        chatId: UUID,
        senderId: UUID,
        content: MessageContent,
        timestamp: Date = Date(),
        status: MessageStatus = .sent,
        replyTo: UUID? = nil,
        isEncrypted: Bool = true,
        reactions: [MessageReaction] = [],
        isEdited: Bool = false,
        editedAt: Date? = nil
    ) {
        self.id = id
        self.chatId = chatId
        self.senderId = senderId
        self.content = content
        self.timestamp = timestamp
        self.status = status
        self.replyTo = replyTo
        self.isEncrypted = isEncrypted
        self.reactions = reactions
        self.isEdited = isEdited
        self.editedAt = editedAt
    }
}

enum MessageContent: Codable, Equatable {
    case text(String)
    case image(url: String, caption: String?)
    case video(url: String, thumbnail: String?, duration: TimeInterval)
    case audio(url: String, duration: TimeInterval)
    case document(url: String, name: String, size: Int64)
    case sticker(packId: String, stickerId: String, isAnimated: Bool)
    case voiceNote(url: String, duration: TimeInterval, waveform: [Float])
    case location(latitude: Double, longitude: Double, name: String?)
    case contact(name: String, phone: String)
    case systemEvent(text: String)

    var preview: String {
        switch self {
        case .text(let t): return t
        case .image: return "📷 Фото"
        case .video: return "🎬 Видео"
        case .audio: return "🎵 Аудио"
        case .document(_, let name, _): return "📄 \(name)"
        case .sticker: return "😊 Стикер"
        case .voiceNote: return "🎤 Голосовое сообщение"
        case .location: return "📍 Местоположение"
        case .contact(let name, _): return "👤 \(name)"
        case .systemEvent(let t): return t
        }
    }
}

enum MessageStatus: String, Codable {
    case sending
    case sent
    case delivered
    case read
    case failed

    var icon: String {
        switch self {
        case .sending: return "clock"
        case .sent: return "checkmark"
        case .delivered: return "checkmark.circle"
        case .read: return "checkmark.circle.fill"
        case .failed: return "exclamationmark.circle"
        }
    }
}

struct MessageReaction: Codable, Equatable {
    let emoji: String
    let userId: UUID
    let timestamp: Date
}
