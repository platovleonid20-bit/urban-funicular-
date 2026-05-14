import Foundation
import SwiftUI

struct User: Identifiable, Codable, Equatable {
    let id: UUID
    var username: String
    var displayName: String
    var avatarURL: String?
    var bio: String
    var phoneNumber: String
    var isOnline: Bool
    var lastSeen: Date
    var sparkBalance: Int
    var isPremium: Bool
    var premiumExpiry: Date?
    var publicKey: String
    var privacySettings: PrivacySettings

    static let preview = User(
        id: UUID(),
        username: "alex_spark",
        displayName: "Alex Johnson",
        avatarURL: nil,
        bio: "Hey there! I use SparkMessenger.",
        phoneNumber: "+7 999 123-45-67",
        isOnline: true,
        lastSeen: Date(),
        sparkBalance: 250,
        isPremium: false,
        premiumExpiry: nil,
        publicKey: "mock_public_key",
        privacySettings: .default
    )
}

struct PrivacySettings: Codable, Equatable {
    var showLastSeen: VisibilityOption
    var showProfilePhoto: VisibilityOption
    var showBio: VisibilityOption
    var allowCallsFrom: VisibilityOption
    var twoFactorEnabled: Bool
    var readReceipts: Bool
    var disappearingMessages: DisappearingOption

    static let `default` = PrivacySettings(
        showLastSeen: .everyone,
        showProfilePhoto: .everyone,
        showBio: .everyone,
        allowCallsFrom: .everyone,
        twoFactorEnabled: false,
        readReceipts: true,
        disappearingMessages: .off
    )
}

enum VisibilityOption: String, Codable, CaseIterable {
    case everyone = "Все"
    case contacts = "Контакты"
    case nobody = "Никто"
}

enum DisappearingOption: String, Codable, CaseIterable {
    case off = "Выкл"
    case oneDay = "1 день"
    case oneWeek = "1 неделя"
    case oneMonth = "1 месяц"

    var seconds: TimeInterval? {
        switch self {
        case .off: return nil
        case .oneDay: return 86400
        case .oneWeek: return 604800
        case .oneMonth: return 2592000
        }
    }
}
