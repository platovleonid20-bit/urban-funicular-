package com.sparkmessenger.models

import java.util.UUID

// ===== Пользователь =====

data class User(
    val id: UUID = UUID.randomUUID(),
    val username: String,
    val displayName: String,
    val avatarURL: String? = null,
    val bio: String = "",
    val phoneNumber: String = "",
    val isOnline: Boolean = false,
    val lastSeen: Long = System.currentTimeMillis(),
    val sparkBalance: Int = 0,
    val isPremium: Boolean = false,
    val premiumExpiry: Long? = null,
    val publicKey: String = "",
    val privacySettings: PrivacySettings = PrivacySettings.default
) {
    companion object {
        val preview = User(
            username = "alex_spark",
            displayName = "Alex Johnson",
            bio = "Hey there! I use SparkMessenger.",
            phoneNumber = "+7 999 123-45-67",
            isOnline = true,
            sparkBalance = 250
        )
    }
}

enum class VisibilityOption(val rawValue: String) {
    EVERYONE("Все"),
    CONTACTS("Контакты"),
    NOBODY("Никто")
}

enum class DisappearingOption(val rawValue: String) {
    OFF("Выкл"),
    ONE_DAY("1 день"),
    ONE_WEEK("1 неделя"),
    ONE_MONTH("1 месяц");

    val seconds: Long? get() = when (this) {
        OFF -> null
        ONE_DAY -> 86400L
        ONE_WEEK -> 604800L
        ONE_MONTH -> 2592000L
    }
}

data class PrivacySettings(
    var showLastSeen: VisibilityOption = VisibilityOption.EVERYONE,
    var showProfilePhoto: VisibilityOption = VisibilityOption.EVERYONE,
    var showBio: VisibilityOption = VisibilityOption.EVERYONE,
    var allowCallsFrom: VisibilityOption = VisibilityOption.EVERYONE,
    var twoFactorEnabled: Boolean = false,
    var readReceipts: Boolean = true,
    var disappearingMessages: DisappearingOption = DisappearingOption.OFF
) {
    companion object {
        val default = PrivacySettings()
    }
}

// ===== Чат =====

sealed class ChatType {
    data class Direct(val user: User) : ChatType()
    data class Group(val name: String, val avatarURL: String? = null) : ChatType()
    data class Channel(val name: String, val avatarURL: String? = null) : ChatType()
}

data class ChatTheme(
    val id: String,
    val name: String,
    val gradientColors: List<String> = emptyList(),
    val bubbleColorSent: String = "5B5BD6",
    val bubbleColorReceived: String = "FFFFFF",
    val textColorSent: String = "FFFFFF",
    val textColorReceived: String = "1C1C1E",
    val sparkCost: Int = 0
) {
    companion object {
        val default = ChatTheme(
            id = "default",
            name = "Стандарт",
            bubbleColorSent = "5B5BD6",
            bubbleColorReceived = "FFFFFF",
            textColorSent = "FFFFFF",
            textColorReceived = "1C1C1E"
        )
        val themes = listOf(
            default,
            ChatTheme(
                id = "ocean", name = "Океан",
                gradientColors = listOf("2193B0", "6DD5ED"),
                bubbleColorSent = "2193B0", sparkCost = 75
            ),
            ChatTheme(
                id = "forest", name = "Лес",
                gradientColors = listOf("134E5E", "71B280"),
                bubbleColorSent = "2ECC71", sparkCost = 75
            ),
            ChatTheme(
                id = "aurora", name = "Аврора",
                gradientColors = listOf("00C9FF", "92FE9D", "FF6B6B"),
                bubbleColorSent = "00C9FF", sparkCost = 150
            )
        )
    }
}

data class Chat(
    val id: UUID = UUID.randomUUID(),
    val type: ChatType,
    val members: List<UUID> = emptyList(),
    val admins: List<UUID> = emptyList(),
    val lastMessage: Message? = null,
    val unreadCount: Int = 0,
    val isMuted: Boolean = false,
    val isPinned: Boolean = false,
    val theme: ChatTheme = ChatTheme.default,
    val encryptionEnabled: Boolean = true,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis()
) {
    val displayName: String get() = when (type) {
        is ChatType.Direct -> type.user.displayName
        is ChatType.Group -> type.name
        is ChatType.Channel -> type.name
    }

    val avatarURL: String? get() = when (type) {
        is ChatType.Direct -> type.user.avatarURL
        is ChatType.Group -> type.avatarURL
        is ChatType.Channel -> type.avatarURL
    }
}

// ===== Сообщение =====

sealed class MessageContent {
    data class Text(val text: String) : MessageContent()
    data class Image(val url: String, val caption: String? = null) : MessageContent()
    data class Video(val url: String, val thumbnail: String? = null, val duration: Double = 0.0) : MessageContent()
    data class Audio(val url: String, val duration: Double = 0.0) : MessageContent()
    data class Document(val url: String, val name: String, val size: Long = 0L) : MessageContent()
    data class Sticker(val packId: String, val stickerId: String, val isAnimated: Boolean = false) : MessageContent()
    data class VoiceNote(val url: String, val duration: Double = 0.0, val waveform: List<Float> = emptyList()) : MessageContent()
    data class Location(val latitude: Double, val longitude: Double, val name: String? = null) : MessageContent()
    data class Contact(val name: String, val phone: String) : MessageContent()
    data class SystemEvent(val text: String) : MessageContent()

    val preview: String get() = when (this) {
        is Text -> text
        is Image -> caption ?: "Фото"
        is Video -> "Видео"
        is Audio -> "Аудио"
        is Document -> "📄 $name"
        is Sticker -> "😊 Стикер"
        is VoiceNote -> "🎤 Голосовое сообщение"
        is Location -> "📍 Местоположение"
        is Contact -> "👤 $name"
        is SystemEvent -> text
    }
}

enum class MessageStatus { SENDING, SENT, DELIVERED, READ, FAILED }

data class MessageReaction(
    val emoji: String,
    val userId: UUID,
    val timestamp: Long = System.currentTimeMillis()
)

data class Message(
    val id: UUID = UUID.randomUUID(),
    val chatId: UUID,
    val senderId: UUID,
    val content: MessageContent,
    val timestamp: Long = System.currentTimeMillis(),
    val status: MessageStatus = MessageStatus.SENT,
    val replyTo: UUID? = null,
    val isEncrypted: Boolean = true,
    val reactions: List<MessageReaction> = emptyList(),
    val isEdited: Boolean = false,
    val editedAt: Long? = null
) {
    val jarvText: String get() = when (content) {
        is MessageContent.Text -> content.text
        is MessageContent.Image -> content.caption ?: "Фото"
        is MessageContent.Video -> "Видео"
        is MessageContent.Audio -> "Аудио"
        is MessageContent.Document -> "Документ: ${content.name}"
        is MessageContent.Sticker -> "Стикер"
        is MessageContent.VoiceNote -> "Голосовое сообщение"
        is MessageContent.Location -> "Геолокация"
        is MessageContent.Contact -> "Контакт: ${content.name}"
        is MessageContent.SystemEvent -> content.text
    }
}
