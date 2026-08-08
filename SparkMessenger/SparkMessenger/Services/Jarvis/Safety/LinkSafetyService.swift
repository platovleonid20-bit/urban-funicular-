import Foundation

/// Вердикт по одной ссылке (F27).
struct LinkVerdict {
    let url: String
    let isSafe: Bool
    let reason: String
}

/// Проверка ссылок на фишинг (F27): локальные чёрные списки + эвристики, без сети.
enum LinkSafetyService {

    /// Популярные сокращатели — назначение скрыто.
    static let shorteners: Set<String> = [
        "bit.ly", "goo.gl", "t.co", "tinyurl.com", "is.gd", "clck.ru", "cutt.ly",
        "rb.gy", "shorturl.at", "buff.ly", "ow.ly", "rebrand.ly", "s.id", "tiny.cc"
    ]

    /// Известные мошеннические домены (примеры из публичных фид-листов).
    static let suspiciousDomains: Set<String> = [
        "free-sparks.top", "spark-winner.xyz", "crypto-airdrop.club", "secure-login.xyz",
        "account-verify.ru", "bank-alert.online", "wallet-check.site", "win-sparks.info",
        "viber-verify.top", "telegram-login.club"
    ]

    /// Слова, которые мошенники часто вставляют в домены.
    static let suspiciousKeywords = ["login", "signin", "verify", "secure", "account", "update",
                                     "bank", "wallet", "password", "confirm", "bonus", "airdrop",
                                     "prize", "winner", "free", "sparks", "viber", "telegram"]

    /// TLD, которые преобладают в мошеннических доменах.
    static let riskyTLDs = ["xyz", "top", "club", "online", "site", "info", "click", "link", "buzz", "icu"]

    /// Извлечь все ссылки из текста.
    static func extractLinks(from text: String) -> [String] {
        let pattern = #"https?://[^\s<>"»]+|www\.[^\s<>"»]+"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = text as NSString
        return regex.matches(in: text, range: NSRange(location: 0, length: ns.length)).map {
            ns.substring(with: $0.range)
        }
    }

    /// Проверить все ссылки в тексте.
    static func analyze(_ text: String) -> [LinkVerdict] {
        extractLinks(from: text).map { check($0) }
    }

    /// Проверить одну ссылку.
    static func check(_ raw: String) -> LinkVerdict {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()

        var url = lower
        if !url.hasPrefix("http") {
            url = "https://" + url
        }

        // Обфускация: «@» до первого слеша пути (скрытый адрес).
        if let hostEnd = url.range(of: "/", options: .backwards),
           let at = url.range(of: "@"),
           at.upperBound < hostEnd.lowerBound {
            return LinkVerdict(url: trimmed, isSafe: false, reason: "URL содержит скрытый адрес («@») — частый приём фишинга")
        }

        guard let domain = host(from: url) else {
            return LinkVerdict(url: trimmed, isSafe: false, reason: "не удалось разобрать адрес")
        }

        // IP-адрес вместо домена.
        if isIPAddress(domain) {
            return LinkVerdict(url: trimmed, isSafe: false, reason: "домен — IP-адрес вместо имени, типично для фишинга")
        }

        // Сокращатель.
        if shorteners.contains(where: { domain == $0 || domain.hasSuffix("." + $0) }) {
            return LinkVerdict(url: trimmed, isSafe: false, reason: "сокращатель ссылок — конечный адрес скрыт")
        }

        // Чёрный список.
        if suspiciousDomains.contains(where: { domain == $0 || domain.hasSuffix("." + $0) }) {
            return LinkVerdict(url: trimmed, isSafe: false, reason: "домен в списке мошеннических")
        }

        // Ключевые слова + рискованный TLD.
        let tld = domain.components(separatedBy: ".").last ?? ""
        let keywordHit = suspiciousKeywords.first { domain.contains($0) }
        if let keyword = keywordHit, riskyTLDs.contains(tld) {
            return LinkVerdict(url: trimmed, isSafe: false, reason: "подозрительное сочетание «\(keyword)» и домена .\(tld)")
        }

        // Ключевые слова в домене без рискового TLD — мягкое предупреждение.
        if let keyword = keywordHit {
            return LinkVerdict(url: trimmed, isSafe: true, reason: "домен содержит «\(keyword)» — проверь адрес внимательно")
        }

        // Без SSL.
        if lower.hasPrefix("http://") {
            return LinkVerdict(url: trimmed, isSafe: true, reason: "нет SSL-шифрования (http://) — лучше не вводить данные")
        }

        return LinkVerdict(url: trimmed, isSafe: true, reason: "известный формат, SSL подключён")
    }

    // MARK: - Приватные хелперы

    private static func host(from url: String) -> String? {
        let withoutProtocol = url
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
        let host = withoutProtocol.split(separator: "/").first.map(String.init) ?? withoutProtocol
        let noPort = host.split(separator: ":").first.map(String.init) ?? host
        return noPort.replacingOccurrences(of: "^www\\.", with: "", options: .regularExpression)
    }

    private static func isIPAddress(_ host: String) -> Bool {
        let pattern = #"^\d{1,3}(\.\d{1,3}){3}$"#
        return host.range(of: pattern, options: .regularExpression) != nil
    }
}
