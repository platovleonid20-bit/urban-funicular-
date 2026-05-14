import Foundation
import SwiftUI

struct Chat: Identifiable, Codable, Equatable {
    let id: UUID
    var type: ChatType
    var members: [UUID]
    var admins: [UUID]
    var lastMessage: Message?
    var unreadCount: Int
    var isMuted: Bool
    var isPinned: Bool
    var theme: ChatTheme
    var encryptionEnabled: Bool
    var createdAt: Date
    var updatedAt: Date

    var displayName: String {
        switch type {
        case .direct(let user): return user.displayName
        case .group(let name, _): return name
        case .channel(let name, _): return name
        }
    }

    var avatarURL: String? {
        switch type {
        case .direct(let user): return user.avatarURL
        case .group(_, let url): return url
        case .channel(_, let url): return url
        }
    }

    static let previews: [Chat] = [
        Chat(
            id: UUID(),
            type: .direct(user: User.preview),
            members: [UUID(), UUID()],
            admins: [],
            lastMessage: nil,
            unreadCount: 3,
            isMuted: false,
            isPinned: true,
            theme: .default,
            encryptionEnabled: true,
            createdAt: Date().addingTimeInterval(-86400),
            updatedAt: Date()
        )
    ]
}

enum ChatType: Codable, Equatable {
    case direct(user: User)
    case group(name: String, avatarURL: String?)
    case channel(name: String, avatarURL: String?)
}

struct ChatTheme: Codable, Equatable {
    var id: String
    var name: String
    var backgroundType: BackgroundType
    var bubbleColorSent: String
    var bubbleColorReceived: String
    var textColorSent: String
    var textColorReceived: String
    var sparkCost: Int

    enum BackgroundType: Codable, Equatable {
        case solid(color: String)
        case gradient(colors: [String], angle: Double)
        case pattern(name: String)
        case custom(imageURL: String)
    }

    static let `default` = ChatTheme(
        id: "default",
        name: "По умолчанию",
        backgroundType: .solid(color: "F5F5F5"),
        bubbleColorSent: "6C63FF",
        bubbleColorReceived: "FFFFFF",
        textColorSent: "FFFFFF",
        textColorReceived: "1C1C1E",
        sparkCost: 0
    )

    static let allThemes: [ChatTheme] = [
        .default,
        ChatTheme(
            id: "midnight",
            name: "Полночь",
            backgroundType: .gradient(colors: ["0F0C29", "302B63", "24243E"], angle: 135),
            bubbleColorSent: "6C63FF",
            bubbleColorReceived: "1E1E2E",
            textColorSent: "FFFFFF",
            textColorReceived: "EFEFEF",
            sparkCost: 50
        ),
        ChatTheme(
            id: "ocean",
            name: "Океан",
            backgroundType: .gradient(colors: ["0093E9", "80D0C7"], angle: 160),
            bubbleColorSent: "0093E9",
            bubbleColorReceived: "FFFFFF",
            textColorSent: "FFFFFF",
            textColorReceived: "1C1C1E",
            sparkCost: 50
        ),
        ChatTheme(
            id: "sakura",
            name: "Сакура",
            backgroundType: .gradient(colors: ["FFB7C5", "FFF0F3"], angle: 45),
            bubbleColorSent: "E91E8C",
            bubbleColorReceived: "FFFFFF",
            textColorSent: "FFFFFF",
            textColorReceived: "1C1C1E",
            sparkCost: 75
        ),
        ChatTheme(
            id: "forest",
            name: "Лес",
            backgroundType: .gradient(colors: ["134E5E", "71B280"], angle: 90),
            bubbleColorSent: "2ECC71",
            bubbleColorReceived: "FFFFFF",
            textColorSent: "FFFFFF",
            textColorReceived: "1C1C1E",
            sparkCost: 75
        ),
        ChatTheme(
            id: "aurora",
            name: "Аврора",
            backgroundType: .gradient(colors: ["00C9FF", "92FE9D", "FF6B6B"], angle: 120),
            bubbleColorSent: "00C9FF",
            bubbleColorReceived: "FFFFFF",
            textColorSent: "FFFFFF",
            textColorReceived: "1C1C1E",
            sparkCost: 150
        )
    ]
}
