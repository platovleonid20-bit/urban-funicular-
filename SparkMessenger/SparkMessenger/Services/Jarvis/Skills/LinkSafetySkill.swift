import Foundation

/// link.safety (F27) — проверка ссылок и сообщений на фишинг.
@MainActor
final class LinkSafetySkill: JarvisSkill {
    var id: String { "link.safety" }
    var title: String { "Проверка ссылок" }
    var icon: String { "shield.lefthalf.filled" }
    var summary: String { "проверяет ссылки на фишинг («проверь ссылку …», «это безопасно?»)" }
    var keywords: [String] {
        ["проверь ссылку", "проверь сайт", "проверь сообщение", "безопасно ли", "безопасна ли",
         "это фишинг", "фишинг", "мошенническ", "подозрительн", "не переходить"]
    }

    func execute(_ input: String, context: SkillContext) -> SkillOutput {
        let verdicts = LinkSafetyService.analyze(input)

        if verdicts.isEmpty {
            return SkillOutput(
                text: "В этом сообщении ссылок не вижу. Пришли ссылку или текст — например: «Проверь ссылку bit.ly/xyz».",
                suggestions: ["Проверь ссылку bit.ly/xyz", "Проверь https://apple.com"]
            )
        }

        let lines = verdicts.map { verdict in
            let icon = verdict.isSafe ? "✅" : "⚠️"
            return "\(icon) \(verdict.url) — \(verdict.reason)"
        }.joined(separator: "\n")

        let anyUnsafe = verdicts.contains { !$0.isSafe }
        let text: String
        if anyUnsafe {
            text = "Обнаружена подозрительная ссылка:\n\(lines)\n\nНе переходи по ней и не вводи данные."
        } else {
            text = "Ссылки безопасны:\n\(lines)"
        }
        return SkillOutput(text: text, suggestions: ["Проверить ещё", "Что ты умеешь?"])
    }
}
