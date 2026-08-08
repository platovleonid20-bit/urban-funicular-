import Foundation

/// privacy.settings — настройки приватности: показ, смена с подтверждением.
@MainActor
final class PrivacySettingsSkill: JarvisSkill {
    var id: String { "privacy.settings" }
    var title: String { "Настройки приватности" }
    var icon: String { "gear" }
    var summary: String { "показывает и меняет настройки приватности с подтверждением" }
    var keywords: [String] {
        ["приватн", "настройк", "кто видит", "скрой", "2fa", "двухфактор", "последн", "прочитан", "прочтени",
         "исчезающ", "конфиденц", "безопасн", "контакт", "скрыть"]
    }

    func execute(_ input: String, context: SkillContext) -> SkillOutput {
        let lower = input.lowercased()
        let words = lower.components(separatedBy: .alphanumerics.inverted).filter { !$0.isEmpty }

        // 1. Прямые команды видимости («скрой», «никому», «контактам»).
        let wantsVisibilityChange = lower.contains("скрой") || lower.contains("скрыть")
            || words.contains("никому") || words.contains("контактам") || words.contains("контактов")
            || (words.contains("всем") && (lower.contains("показ") || lower.contains("приватн")))
        if wantsVisibilityChange {
            let visibility: VisibilityOption
            if lower.contains("скрой") || lower.contains("скрыть") || words.contains("никому") {
                visibility = .nobody
            } else if words.contains("контактам") || words.contains("контактов") {
                visibility = .contacts
            } else {
                visibility = .everyone
            }
            let target = targetName(from: lower)
            return propose(context: context, summary: "\(target): \(visibility.rawValue.lowercased())", apply: {
                context.user.privacySettings = self.updated(context.user.privacySettings, visibility: visibility, lower: lower)
            })
        }

        // 2. Двухфакторная аутентификация.
        if lower.contains("2fa") || lower.contains("двухфактор") || lower.contains("двух фактор") {
            let isEnabled = context.user.privacySettings.twoFactorEnabled
            if lower.contains("выключ") {
                return propose(context: context, summary: "двухфакторная аутентификация выключена", apply: {
                    context.user.privacySettings.twoFactorEnabled = false
                })
            }
            if lower.contains("включ") {
                return propose(context: context, summary: "двухфакторная аутентификация включена", apply: {
                    context.user.privacySettings.twoFactorEnabled = true
                })
            }
            return SkillOutput(
                text: "2FA сейчас \(isEnabled ? "включена 🔒" : "выключена").\n\n2FA защищает аккаунт: при входе с нового устройства нужен код, даже если пароль украдут.",
                suggestions: ["Включить 2FA", "Что такое 2FA?"]
            )
        }

        // 3. Исчезающие сообщения.
        if lower.contains("исчезающ") {
            let current = context.user.privacySettings.disappearingMessages.rawValue
            if lower.contains("месяц") {
                return propose(context: context, summary: "исчезающие сообщения: 1 месяц", apply: {
                    context.user.privacySettings.disappearingMessages = .oneMonth
                })
            }
            if lower.contains("неделю") {
                return propose(context: context, summary: "исчезающие сообщения: 1 неделя", apply: {
                    context.user.privacySettings.disappearingMessages = .oneWeek
                })
            }
            if lower.contains("1 день") || lower.contains("день") {
                return propose(context: context, summary: "исчезающие сообщения: 1 день", apply: {
                    context.user.privacySettings.disappearingMessages = .oneDay
                })
            }
            if lower.contains("выключ") || lower.contains("отключ") || lower.contains("выкл") {
                return propose(context: context, summary: "исчезающие сообщения выключены", apply: {
                    context.user.privacySettings.disappearingMessages = .off
                })
            }
            return SkillOutput(
                text: "Исчезающие сообщения сейчас: \(current).\n\nСообщения удалятся у обоих участников через выбранный срок.",
                suggestions: ["Исчезающие: 1 день", "Исчезающие: 1 неделя", "Исчезающие: выкл"]
            )
        }

        // 4. Отчёты о прочтении.
        if lower.contains("прочитан") || lower.contains("прочтени") || lower.contains("отчёты") || lower.contains("отчеты") || lower.contains("receipt") {
            let current = context.user.privacySettings.readReceipts
            if lower.contains("включ") {
                return propose(context: context, summary: "отчёты о прочтении включены", apply: {
                    context.user.privacySettings.readReceipts = true
                })
            }
            if lower.contains("выключ") {
                return propose(context: context, summary: "отчёты о прочтении выключены", apply: {
                    context.user.privacySettings.readReceipts = false
                })
            }
            return SkillOutput(
                text: "Отчёты о прочтении: \(current ? "включены" : "выключены").\n\nСобеседник видит статус «прочитано».",
                suggestions: ["Включить отчёты", "Выключить отчёты", "Настройки приватности"]
            )
        }

        // 5. Детали видимости.
        if lower.contains("показ") || lower.contains("кто видит") || lower.contains("последн")
            || lower.contains("онлайн") || lower.contains("статус") || lower.contains("фото")
            || lower.contains("аватар") || lower.contains("био") || lower.contains("звонк") {
            return SkillOutput(
                text: "Сейчас:\n\(statusText(context.user.privacySettings))\n\nКому показывать?",
                suggestions: ["Всем", "Контактам", "Никому"]
            )
        }

        // 6. Общее состояние.
        return SkillOutput(
            text: "Текущие настройки приватности:\n\(statusText(context.user.privacySettings))\n\nЧто поменять?",
            suggestions: ["Скрой от всех", "Включить 2FA", "Исчезающие сообщения"]
        )
    }

    // MARK: - Хелперы

    private func propose(context: SkillContext, summary: String, apply: @escaping () -> Void) -> SkillOutput {
        context.pendingConfirmation = PendingConfirmation(summary: summary, apply: apply)
        return SkillOutput(
            text: "Предлагаю: \(summary).\n\nПодтвердить?",
            suggestions: ["Подтвердить", "Отмена"]
        )
    }

    private func statusText(_ p: PrivacySettings) -> String {
        "• «был(а)» — \(p.showLastSeen.rawValue)\n• Фото — \(p.showProfilePhoto.rawValue)\n• Био — \(p.showBio.rawValue)\n• Звонки — \(p.allowCallsFrom.rawValue)\n• 2FA — \(p.twoFactorEnabled ? "включена" : "выключена")\n• Прочтения — \(p.readReceipts ? "вкл" : "выкл")\n• Исчезающие — \(p.disappearingMessages.rawValue)"
    }

    private func targetName(from lower: String) -> String {
        if lower.contains("последн") || lower.contains("статус") || lower.contains("онлайн") { return "статус «был(а)»" }
        if lower.contains("фото") || lower.contains("аватар") { return "фото профиля" }
        if lower.contains("био") { return "био" }
        if lower.contains("звонк") { return "входящие звонки" }
        return "данные профиля"
    }

    private func updated(_ settings: PrivacySettings, visibility: VisibilityOption, lower: String) -> PrivacySettings {
        var s = settings
        var matched = false
        if lower.contains("последн") || lower.contains("статус") || lower.contains("онлайн") { s.showLastSeen = visibility; matched = true }
        if lower.contains("фото") || lower.contains("аватар") { s.showProfilePhoto = visibility; matched = true }
        if lower.contains("био") { s.showBio = visibility; matched = true }
        if lower.contains("звонк") { s.allowCallsFrom = visibility; matched = true }
        if !matched {
            s.showLastSeen = visibility
            s.showProfilePhoto = visibility
            s.showBio = visibility
            s.allowCallsFrom = visibility
        }
        return s
    }
}
