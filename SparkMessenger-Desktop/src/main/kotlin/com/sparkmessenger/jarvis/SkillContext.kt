package com.sparkmessenger.jarvis

import com.sparkmessenger.data.SampleData
import com.sparkmessenger.models.Chat
import com.sparkmessenger.models.Message
import com.sparkmessenger.models.User
import java.util.UUID

/**
 * Живое состояние агента: данные приложения и настройки, с которыми работают скиллы.
 */
class SkillContext(
    val user: User = User.preview,
    val chats: List<Chat> = SampleData.chats,
    val messages: List<Message> = SampleData.messages,
    val reminders: JarvisReminderStore,
    val memory: JarvisMemoryStore,
    val scheduler: MessageScheduler
) {
    /** Изменение, ожидающее подтверждения пользователя. */
    var pendingConfirmation: PendingConfirmation? = null

    fun chatById(id: UUID): Chat? = chats.firstOrNull { it.id == id }

    fun chatNamed(name: String): Chat? {
        val lower = name.lowercase()
        return chats.firstOrNull { it.displayName.lowercase().contains(lower) }
            ?: chats.firstOrNull { lower.contains(it.displayName.lowercase()) }
    }

    fun messagesIn(chat: Chat): List<Message> =
        messages.filter { it.chatId == chat.id }.sortedBy { it.timestamp }

    /** Чат с самым свежим обсуждением — кандидат для резюме по умолчанию. */
    fun mostRecentChat(): Chat? = chats.maxByOrNull { it.updatedAt }
}
