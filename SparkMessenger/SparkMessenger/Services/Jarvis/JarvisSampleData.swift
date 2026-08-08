import Foundation

/// Демо-данные агента: чаты и сообщения, чтобы скиллы chat.search / chat.summarize
/// возвращали реальный результат ещё до подключения базы данных.
enum JarvisSampleData {
    static let meID = User.preview.id

    static let anna = User(
        id: UUID(),
        username: "anya",
        displayName: "Аня",
        avatarURL: nil,
        bio: "Дизайнер",
        phoneNumber: "+7 900 111-22-33",
        isOnline: true,
        lastSeen: Date(),
        sparkBalance: 120,
        isPremium: false,
        premiumExpiry: nil,
        publicKey: "key_anna",
        privacySettings: .default
    )

    static let mom = User(
        id: UUID(),
        username: "mama",
        displayName: "Мама",
        avatarURL: nil,
        bio: "",
        phoneNumber: "+7 900 444-55-66",
        isOnline: false,
        lastSeen: Date().addingTimeInterval(-3600),
        sparkBalance: 40,
        isPremium: true,
        premiumExpiry: Date().addingTimeInterval(86400 * 30),
        publicKey: "key_mom",
        privacySettings: .default
    )

    static let annaChat = Chat(
        id: UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA")!,
        type: .direct(user: anna),
        members: [meID, anna.id],
        admins: [],
        lastMessage: nil,
        unreadCount: 2,
        isMuted: false,
        isPinned: true,
        theme: .default,
        encryptionEnabled: true,
        createdAt: Date().addingTimeInterval(-86400 * 60),
        updatedAt: Date().addingTimeInterval(-3600)
    )

    static let momChat = Chat(
        id: UUID(uuidString: "BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB")!,
        type: .direct(user: mom),
        members: [meID, mom.id],
        admins: [],
        lastMessage: nil,
        unreadCount: 0,
        isMuted: false,
        isPinned: false,
        theme: .default,
        encryptionEnabled: true,
        createdAt: Date().addingTimeInterval(-86400 * 90),
        updatedAt: Date().addingTimeInterval(-7200)
    )

    static let teamChat = Chat(
        id: UUID(uuidString: "CCCCCCCC-CCCC-CCCC-CCCC-CCCCCCCCCCCC")!,
        type: .group(name: "Команда", avatarURL: nil),
        members: [meID, UUID(), UUID()],
        admins: [meID],
        lastMessage: nil,
        unreadCount: 5,
        isMuted: false,
        isPinned: true,
        theme: .default,
        encryptionEnabled: true,
        createdAt: Date().addingTimeInterval(-86400 * 30),
        updatedAt: Date().addingTimeInterval(-1800)
    )

    static let newsChat = Chat(
        id: UUID(uuidString: "DDDDDDDD-DDDD-DDDD-DDDD-DDDDDDDDDDDD")!,
        type: .channel(name: "Новости Spark", avatarURL: nil),
        members: [meID],
        admins: [],
        lastMessage: nil,
        unreadCount: 1,
        isMuted: true,
        isPinned: false,
        theme: .default,
        encryptionEnabled: false,
        createdAt: Date().addingTimeInterval(-86400 * 14),
        updatedAt: Date().addingTimeInterval(-86400)
    )

    static let chats = [annaChat, momChat, teamChat, newsChat]

    static let messages: [Message] = [
        // Команда
        Message(chatId: teamChat.id, senderId: meID, content: .text("Все, релиз в пятницу в 18:00, не забываем про демо"), timestamp: Date().addingTimeInterval(-86400 * 3)),
        Message(chatId: teamChat.id, senderId: UUID(), content: .text("Кто готовит презентацию?"), timestamp: Date().addingTimeInterval(-86400 * 3 + 1800)),
        Message(chatId: teamChat.id, senderId: meID, content: .text("Я подготовил слайды, скину завтра утром"), timestamp: Date().addingTimeInterval(-86400 * 2)),
        Message(chatId: teamChat.id, senderId: UUID(), content: .text("Нужно ещё обсудить тарифы"), timestamp: Date().addingTimeInterval(-86400 * 2 + 3600)),
        Message(chatId: teamChat.id, senderId: UUID(), content: .text("Давай созвонимся завтра в 11:00"), timestamp: Date().addingTimeInterval(-86400)),
        Message(chatId: teamChat.id, senderId: meID, content: .text("Бюджет утвердили, 120к. Ок?"), timestamp: Date().addingTimeInterval(-3600 * 12)),
        Message(chatId: teamChat.id, senderId: UUID(), content: .text("Ок, тогда я финализирую план"), timestamp: Date().addingTimeInterval(-3600 * 11)),

        // Аня
        Message(chatId: annaChat.id, senderId: anna.id, content: .text("Привет! Пойдём в кино в субботу?"), timestamp: Date().addingTimeInterval(-86400 * 2)),
        Message(chatId: annaChat.id, senderId: meID, content: .text("Давай! На 19:00?"), timestamp: Date().addingTimeInterval(-86400 * 2 + 600)),
        Message(chatId: annaChat.id, senderId: anna.id, content: .text("Отлично, тогда в «Авроре»"), timestamp: Date().addingTimeInterval(-86400 * 2 + 1200)),
        Message(chatId: annaChat.id, senderId: anna.id, content: .text("Не забудь билеты взять)"), timestamp: Date().addingTimeInterval(-3600)),
        Message(chatId: annaChat.id, senderId: meID, content: .text("Взял! Скину тебе ссылку на афишу"), timestamp: Date().addingTimeInterval(-1800)),

        // Мама
        Message(chatId: momChat.id, senderId: mom.id, content: .text("Позвони бабушке, она спрашивала про тебя"), timestamp: Date().addingTimeInterval(-86400)),
        Message(chatId: momChat.id, senderId: meID, content: .text("Ок, позвоню вечером"), timestamp: Date().addingTimeInterval(-86400 + 3600)),
        Message(chatId: momChat.id, senderId: mom.id, content: .text("Что готовить на ужин?"), timestamp: Date().addingTimeInterval(-7200)),
        Message(chatId: momChat.id, senderId: mom.id, content: .text("Купи хлеб и молоко по дороге домой"), timestamp: Date().addingTimeInterval(-3600)),

        // Новости Spark
        Message(chatId: newsChat.id, senderId: UUID(), content: .text("Обновление: исчезающие сообщения теперь во всех чатах"), timestamp: Date().addingTimeInterval(-86400)),
        Message(chatId: newsChat.id, senderId: UUID(), content: .text("Новая коллекция стикеров «Neon Cats» уже в магазине"), timestamp: Date().addingTimeInterval(-3600))
    ]
}
