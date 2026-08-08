package com.sparkmessenger.data

import com.sparkmessenger.models.Chat
import com.sparkmessenger.models.ChatType
import com.sparkmessenger.models.Message
import com.sparkmessenger.models.MessageContent
import com.sparkmessenger.models.PrivacySettings
import com.sparkmessenger.models.User
import java.util.UUID

/**
 * Демо-данные: чаты и сообщения, чтобы скиллы chat.search / chat.summarize
 * возвращали реальный результат ещё до подключения базы данных.
 */
object SampleData {

    val anna = User(
        username = "anya",
        displayName = "Аня",
        bio = "Дизайнер",
        phoneNumber = "+7 900 111-22-33",
        isOnline = true,
        sparkBalance = 120,
        privacySettings = PrivacySettings.default
    )

    val mom = User(
        username = "mama",
        displayName = "Мама",
        bio = "",
        phoneNumber = "+7 900 444-55-66",
        isOnline = false,
        lastSeen = System.currentTimeMillis() - 3600_000L,
        sparkBalance = 40,
        isPremium = true,
        premiumExpiry = System.currentTimeMillis() + 86400_000L * 30
    )

    val meID = User.preview.id

    val annaChat = Chat(
        id = UUID.fromString("AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA"),
        type = ChatType.Direct(anna),
        members = listOf(meID, anna.id),
        unreadCount = 2,
        isPinned = true,
        encryptionEnabled = true,
        createdAt = System.currentTimeMillis() - 86400_000L * 60,
        updatedAt = System.currentTimeMillis() - 3600_000L
    )

    val momChat = Chat(
        id = UUID.fromString("BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB"),
        type = ChatType.Direct(mom),
        members = listOf(meID, mom.id),
        unreadCount = 1,
        encryptionEnabled = true,
        createdAt = System.currentTimeMillis() - 86400_000L * 400,
        updatedAt = System.currentTimeMillis() - 3600_000L
    )

    val teamChat = Chat(
        id = UUID.fromString("CCCCCCCC-CCCC-CCCC-CCCC-CCCCCCCCCCCC"),
        type = ChatType.Group("Команда", null),
        members = listOf(meID, anna.id, UUID.randomUUID()),
        unreadCount = 5,
        isMuted = true,
        encryptionEnabled = false,
        createdAt = System.currentTimeMillis() - 86400_000L * 14,
        updatedAt = System.currentTimeMillis() - 86400_000L
    )

    val newsChat = Chat(
        id = UUID.fromString("DDDDDDDD-DDDD-DDDD-DDDD-DDDDDDDDDDDD"),
        type = ChatType.Channel("Новости Spark", null),
        members = listOf(meID),
        unreadCount = 3,
        encryptionEnabled = true,
        createdAt = System.currentTimeMillis() - 86400_000L * 30,
        updatedAt = System.currentTimeMillis() - 3600_000L
    )

    val chats = listOf(annaChat, momChat, teamChat, newsChat)

    val messages: List<Message> = listOf(
        // Аня — про встречу
        Message(
            chatId = annaChat.id, senderId = anna.id,
            content = MessageContent.Text("Привет! Встречаемся завтра в 19:00 у метро?"),
            timestamp = System.currentTimeMillis() - 86400_000L * 5
        ),
        Message(
            chatId = annaChat.id, senderId = meID,
            content = MessageContent.Text("Да, отлично. Кафе на набережной?"),
            timestamp = System.currentTimeMillis() - 86400_000L * 5 + 600_000L
        ),
        Message(
            chatId = annaChat.id, senderId = anna.id,
            content = MessageContent.Text("Да! Я скинула тебе ссылку на меню"),
            timestamp = System.currentTimeMillis() - 86400_000L * 5 + 1200_000L
        ),
        Message(
            chatId = annaChat.id, senderId = anna.id,
            content = MessageContent.Text("Не забудь про встречу, у меня для тебя сюрприз 🎁"),
            timestamp = System.currentTimeMillis() - 3600_000L
        ),

        // Мама
        Message(
            chatId = momChat.id, senderId = mom.id,
            content = MessageContent.Text("Позвони бабушке, она спрашивала про тебя"),
            timestamp = System.currentTimeMillis() - 86400_000L
        ),
        Message(
            chatId = momChat.id, senderId = meID,
            content = MessageContent.Text("Ок, позвоню вечером"),
            timestamp = System.currentTimeMillis() - 86400_000L + 3600_000L
        ),
        Message(
            chatId = momChat.id, senderId = mom.id,
            content = MessageContent.Text("Что готовить на ужин?"),
            timestamp = System.currentTimeMillis() - 7200_000L
        ),
        Message(
            chatId = momChat.id, senderId = mom.id,
            content = MessageContent.Text("Купи хлеб и молоко по дороге домой"),
            timestamp = System.currentTimeMillis() - 3600_000L
        ),

        // Команда
        Message(
            chatId = teamChat.id, senderId = meID,
            content = MessageContent.Text("Все, релиз в пятницу в 18:00, не забываем про демо"),
            timestamp = System.currentTimeMillis() - 86400_000L * 3
        ),
        Message(
            chatId = teamChat.id, senderId = UUID.randomUUID(),
            content = MessageContent.Text("Кто готовит презентацию?"),
            timestamp = System.currentTimeMillis() - 86400_000L * 3 + 1800_000L
        ),
        Message(
            chatId = teamChat.id, senderId = meID,
            content = MessageContent.Text("Я подготовил слайды, скину завтра утром"),
            timestamp = System.currentTimeMillis() - 86400_000L * 2
        ),
        Message(
            chatId = teamChat.id, senderId = UUID.randomUUID(),
            content = MessageContent.Text("Нужно ещё обсудить тарифы"),
            timestamp = System.currentTimeMillis() - 86400_000L * 2 + 3600_000L
        ),
        Message(
            chatId = teamChat.id, senderId = UUID.randomUUID(),
            content = MessageContent.Text("Давай созвонимся завтра в 11:00"),
            timestamp = System.currentTimeMillis() - 86400_000L
        ),

        // Новости Spark
        Message(
            chatId = newsChat.id, senderId = UUID.randomUUID(),
            content = MessageContent.Text("Обновление: исчезающие сообщения теперь во всех чатах"),
            timestamp = System.currentTimeMillis() - 86400_000L
        ),
        Message(
            chatId = newsChat.id, senderId = UUID.randomUUID(),
            content = MessageContent.Text("Новая коллекция стикеров «Neon Cats» уже в магазине"),
            timestamp = System.currentTimeMillis() - 3600_000L
        )
    )
}
