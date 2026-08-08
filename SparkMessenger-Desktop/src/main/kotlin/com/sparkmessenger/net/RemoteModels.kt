package com.sparkmessenger.net

/** Пользователь с сервера (реальный человек, не бот). */
data class RUser(
    val username: String = "",
    val displayName: String = "",
    val bio: String = "",
    val online: Boolean = false,
    val lastSeen: Long = 0
)

/** Сообщение с сервера. */
data class RMessage(
    val id: String = "",
    val from: String = "",
    val to: String = "",
    val text: String = "",
    val ts: Long = 0,
    val status: String = "delivered" // delivered | read
)

/** Ошибка API с понятным текстом для пользователя. */
class ApiException(message: String) : Exception(message)
