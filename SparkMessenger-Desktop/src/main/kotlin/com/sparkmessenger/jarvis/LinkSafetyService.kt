package com.sparkmessenger.jarvis

import java.util.regex.Pattern

data class LinkVerdict(
    val url: String,
    val isSafe: Boolean,
    val reason: String
)

/**
 * Проверка ссылок на фишинг (F27): локальные чёрные списки + эвристики, без сети.
 */
object LinkSafetyService {

    /** Популярные сокращатели — назначение скрыто. */
    val shorteners: Set<String> = setOf(
        "bit.ly", "goo.gl", "t.co", "tinyurl.com", "is.gd", "clck.ru", "cutt.ly",
        "rb.gy", "shorturl.at", "buff.ly", "ow.ly", "rebrand.ly", "s.id", "tiny.cc"
    )

    /** Известные мошеннические домены (примеры из публичных фид-листов). */
    val suspiciousDomains: Set<String> = setOf(
        "free-sparks.top", "spark-winner.xyz", "crypto-airdrop.club", "secure-login.xyz",
        "account-verify.ru", "bank-alert.online", "wallet-check.site", "win-sparks.info",
        "viber-verify.top", "telegram-login.club"
    )

    /** Слова, которые мошенники часто вставляют в домены. */
    val suspiciousKeywords = listOf(
        "login", "signin", "verify", "secure", "account", "update",
        "bank", "wallet", "password", "confirm", "bonus", "airdrop",
        "prize", "winner", "free", "sparks", "viber", "telegram"
    )

    /** TLD, которые преобладают в мошеннических доменах. */
    val riskyTLDs = setOf("xyz", "top", "club", "online", "site", "info", "click", "link", "buzz", "icu")

    /** Извлечь все ссылки из текста. */
    fun extractLinks(text: String): List<String> {
        val pattern = Pattern.compile("https?://[^\\s<>\"]+|www\\.[^\\s<>\"]+")
        val m = pattern.matcher(text)
        val result = mutableListOf<String>()
        while (m.find()) result.add(m.group())
        return result
    }

    /** Проверить текст: вердикты по всем найденным ссылкам. */
    fun analyze(text: String): List<LinkVerdict> =
        extractLinks(text).map { analyzeLink(it) }

    /** Вердикт по одной ссылке. */
    fun analyzeLink(url: String): LinkVerdict {
        val trimmed = url.trimEnd('.', ',', '!', '?')
        val host = host(trimmed) ?: return LinkVerdict(trimmed, false, "не удалось определить домен")

        val lowerHost = host.lowercase()

        if (suspiciousDomains.any { lowerHost.contains(it) }) {
            return LinkVerdict(trimmed, false, "домен в списке мошеннических")
        }
        if (isIPAddress(lowerHost)) {
            return LinkVerdict(trimmed, false, "ссылка ведёт на IP-адрес — маскировка")
        }
        if (shorteners.any { lowerHost.contains(it) }) {
            return LinkVerdict(trimmed, false, "сокращатель ссылок — назначение скрыто")
        }
        val tld = lowerHost.substringAfterLast('.', "")
        if (riskyTLDs.contains(tld)) {
            return LinkVerdict(trimmed, false, "рискованный домен .$tld — часто используется мошенниками")
        }
        if (lowerHost.contains("@")) {
            return LinkVerdict(trimmed, false, "домен выглядит как «user@example.com» — обфускация")
        }
        if (suspiciousKeywords.any { lowerHost.contains(it) }) {
            return LinkVerdict(trimmed, false, "подозрительные слова в домене (${suspiciousKeywords.first { lowerHost.contains(it) }})")
        }
        if (trimmed.startsWith("http://")) {
            return LinkVerdict(trimmed, false, "нет SSL-шифрования (http://) — лучше не вводить данные")
        }
        return LinkVerdict(trimmed, true, "известный формат, SSL подключён")
    }

    private fun host(url: String): String? {
        var withoutProtocol = url
            .replace("https://", "")
            .replace("http://", "")
        val host = withoutProtocol.split("/").firstOrNull() ?: withoutProtocol
        val noPort = host.split(":").firstOrNull() ?: host
        return noPort.replace(Regex("^www\\."), "")
    }

    private fun isIPAddress(host: String): Boolean =
        Pattern.matches("^\\d{1,3}(\\.\\d{1,3}){3}$", host)
}
