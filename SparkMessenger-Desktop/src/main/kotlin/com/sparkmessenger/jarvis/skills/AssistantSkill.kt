package com.sparkmessenger.jarvis.skills

import com.sparkmessenger.jarvis.JarvisSkill
import com.sparkmessenger.jarvis.SkillContext
import com.sparkmessenger.jarvis.SkillOutput
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * assistant — общие знания про SparkMessenger и базовые ответы (catch-all).
 */
class AssistantSkill : JarvisSkill {
    override val id = "assistant"
    override val title = "Общие знания"
    override val icon = "💡"
    override val summary = "отвечает на вопросы про SparkMessenger и помогает по мелочи"
    override val keywords = listOf(
        "что такое", "почему", "как работает", "расскажи", "объясни", "зачем", "кто такой", "что значит",
        "что умеешь", "ты умеешь", "информаци", "баланс", "spark", "в чем разница", "кто ты",
        "шифровани", "блокиров", "премиум", "разница"
    )

    override fun execute(input: String, context: SkillContext): SkillOutput {
        val lower = input.lowercase()

        if (lower.contains("умеешь") || lower.contains("кто ты")) {
            return capabilities()
        }
        if (lower.contains("шифровани")) {
            return SkillOutput(
                text = "Сквозное шифрование (E2E): сообщение шифруется на твоём устройстве и расшифровывается только у собеседника. Даже сервер SparkMessenger не может прочитать текст. 🔐\n\nСейчас шифрование включено в ${encryptionState(context)}.",
                suggestions = listOf("Как включить шифрование?", "Что ещё умеешь?")
            )
        }
        if (lower.contains("блокиров")) {
            return SkillOutput(
                text = "Блокировка контакта: открой чат → «Подробнее» → «Заблокировать». Заблокированный не сможет писать тебе, звонить и видеть твой статус.\n\nРазблокировка — в настройках приватности.",
                suggestions = listOf("Настройки приватности", "Что ещё умеешь?")
            )
        }
        if (lower.contains("2fa") || lower.contains("двухфактор")) {
            return SkillOutput(
                text = "Двухфакторная аутентификация (2FA) — второй уровень защиты: при входе с нового устройства потребуется код подтверждения. Сейчас она ${if (context.user.privacySettings.twoFactorEnabled) "включена" else "выключена"}.\n\nМогу включить по команде: «Включи 2FA».",
                suggestions = listOf("Включи 2FA", "Что ещё умеешь?")
            )
        }
        if (lower.contains("баланс") || lower.contains("spark")) {
            return SkillOutput(
                text = "Твой баланс Spark — ${context.user.sparkBalance} ⚡. Spark тратятся на стикеры, темы чатов и премиум-функции.\n\nЗаработать: приглашай друзей и проходи ежедневные задания.",
                suggestions = listOf("Что такое премиум?", "Магазин стикеров", "Что ещё умеешь?")
            )
        }
        if (lower.contains("премиум") || lower.contains("разница")) {
            return premiumAnswer(context)
        }
        return generic()
    }

    private fun capabilities() = SkillOutput(
        text = "Я — Jarvis, ассистент SparkMessenger 🤖\n\nВот мои навыки:\n🔍 Поиск по переписке\n📄 Резюме чатов\n✍️ Черновики сообщений\n🌐 Перевод фраз\n⏰ Напоминания\n😊 Подбор стикеров\n🔒 Настройки приватности\n📅 План на день/неделю\n🧠 Память (запоминаю факты)\n⏱ Отложенная отправка сообщений\n🔗 Проверка ссылок на фишинг\n\nСкажи, что нужно — возьмусь сразу!",
        suggestions = listOf("Найди про встречу", "Создать напоминание", "Что такое 2FA?")
    )

    private fun premiumAnswer(context: SkillContext): SkillOutput {
        val user = context.user
        val status = if (user.isPremium) {
            "у тебя активен" + (user.premiumExpiry?.let {
                " до ${dateFormatter.format(Date(it))}"
            } ?: "")
        } else {
            "не подключён"
        }
        return SkillOutput(
            text = "Премиум — $status. Премиум даёт: безлимитные стикеры, эксклюзивные темы чатов, приоритетную поддержку и исчезающие сообщения навсегда.\n\nБаланс Spark: ${user.sparkBalance} ⚡.",
            suggestions = listOf("Мой баланс", "Что ещё умеешь?")
        )
    }

    private fun generic() = SkillOutput(
        text = "Хороший вопрос! Сейчас я работаю офлайн и точно знаю ответы про SparkMessenger: шифрование, баланс Spark, приватность, типы чатов, напоминания.\n\nУточни, что интересует — отвечу подробно.",
        suggestions = listOf("Что такое 2FA?", "Как работает шифрование?", "Мой баланс")
    )

    private fun encryptionState(context: SkillContext): String {
        val enabled = context.chats.count { it.encryptionEnabled }
        return "$enabled из ${context.chats.size} чатов"
    }

    companion object {
        private val dateFormatter = SimpleDateFormat("d MMM yyyy", Locale("ru"))
    }
}
