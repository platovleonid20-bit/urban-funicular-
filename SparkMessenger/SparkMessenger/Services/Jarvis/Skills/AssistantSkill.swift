import Foundation

/// assistant — общие знания про SparkMessenger и базовые ответы (catch-all).
@MainActor
final class AssistantSkill: JarvisSkill {
    var id: String { "assistant" }
    var title: String { "Общие знания" }
    var icon: String { "sparkles" }
    var summary: String { "отвечает на вопросы про SparkMessenger и помогает по мелочи" }
    var keywords: [String] {
        ["что такое", "почему", "как работает", "расскажи", "объясни", "зачем", "кто такой", "что значит",
         "что умеешь", "ты умеешь", "информаци", "баланс", "spark", "в чем разница", "кто ты",
         "шифровани", "блокиров", "премиум", "разница"]
    }

    func execute(_ input: String, context: SkillContext) -> SkillOutput {
        let lower = input.lowercased()

        if lower.contains("умеешь") || lower.contains("кто ты") {
            return capabilities()
        }
        if lower.contains("шифровани") {
            return SkillOutput(
                text: "Сквозное шифрование (E2E): сообщение шифруется на твоём устройстве и расшифровывается только у собеседника. Даже сервер SparkMessenger не может прочитать текст. 🔐\n\nСейчас шифрование включено в \(encryptionState(context)).",
                suggestions: ["Как включить шифрование?", "Что ещё умеешь?"]
            )
        }
        if lower.contains("блокиров") {
            return SkillOutput(
                text: "Блокировка контакта: открой чат → «Подробнее» → «Заблокировать». Заблокированный не сможет писать тебе, звонить и видеть твой статус.\n\nРазблокировка — в настройках приватности.",
                suggestions: ["Настройки приватности", "Что ещё умеешь?"]
            )
        }
        if lower.contains("2fa") || lower.contains("двухфактор") {
            return SkillOutput(
                text: "2FA (двухфакторная аутентификация) — второй уровень защиты: при входе с нового устройства нужен код. Даже если пароль украдут, аккаунт останется твоим. 🔒",
                suggestions: ["Включить 2FA", "Настройки приватности"]
            )
        }
        if lower.contains("исчезающ") {
            return SkillOutput(
                text: "Исчезающие сообщения удаляются автоматически через выбранный срок (1 день, неделя, месяц) у обоих участников. Включается в настройках чата.",
                suggestions: ["Включить исчезающие", "Настройки приватности"]
            )
        }
        if lower.contains("spark") || lower.contains("баланс") {
            let user = context.user
            let premium = user.isPremium
                ? "Premium активен до \(Self.dateFormatter.string(from: user.premiumExpiry ?? Date()))"
                : "Premium не активен"
            return SkillOutput(
                text: "Баланс Spark: \(user.sparkBalance) ⚡️\n\nSpark — внутренняя валюта SparkMessenger: стикерпаки, темы оформления, премиум-фичи.\n\(premium).",
                suggestions: ["Пополнить", "В магазин", "Что ещё умеешь?"]
            )
        }
        if lower.contains("разница") {
            return SkillOutput(
                text: "Разница между типами чатов:\n\n• Личный — 1 на 1, шифрование всегда\n• Группа — до 500 участников, общие темы и админы\n• Канал — вещание: пишут админы, читают все",
                suggestions: ["Создать группу", "Что ещё умеешь?"]
            )
        }
        return generic()
    }

    // MARK: - Ответы

    private func capabilities() -> SkillOutput {
        SkillOutput(
            text: "Мои скиллы:\n\n🔍 chat.search — поиск по переписке\n📄 chat.summarize — резюме чата\n✍️ message.draft — черновики сообщений\n🌐 translate — перевод фраз\n⏰ reminder — напоминания\n😊 sticker.suggest — стикеры под настроение\n🔒 privacy.settings — настройки приватности\n📅 planner — план на день/неделю\n🛡 safety — защита от небезопасных запросов\n\nСкажи «найди про встречу» или «спланируй неделю» — и проверим 😉",
            suggestions: ["Написать сообщение", "Создать напоминание", "Что такое 2FA?"]
        )
    }

    private func generic() -> SkillOutput {
        SkillOutput(
            text: "Хороший вопрос! Сейчас я работаю офлайн и точно знаю ответы про SparkMessenger: шифрование, баланс Spark, приватность, типы чатов, напоминания.\n\nУточни, что интересует — отвечу подробно.",
            suggestions: ["Что такое 2FA?", "Как работает шифрование?", "Мой баланс"]
        )
    }

    private func encryptionState(_ context: SkillContext) -> String {
        let enabled = context.chats.filter(\.encryptionEnabled).count
        return "\(enabled) из \(context.chats.count) чатов"
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMM yyyy"
        return formatter
    }()
}
