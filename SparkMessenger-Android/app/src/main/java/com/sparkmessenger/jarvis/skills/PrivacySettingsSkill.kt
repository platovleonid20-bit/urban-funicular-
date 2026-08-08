package com.sparkmessenger.jarvis.skills

import com.sparkmessenger.jarvis.JarvisSkill
import com.sparkmessenger.jarvis.PendingConfirmation
import com.sparkmessenger.jarvis.SkillContext
import com.sparkmessenger.jarvis.SkillOutput
import com.sparkmessenger.models.VisibilityOption

/**
 * privacy.settings — настройки приватности: показ, смена с подтверждением.
 */
class PrivacySettingsSkill : JarvisSkill {
    override val id = "privacy.settings"
    override val title = "Настройки приватности"
    override val icon = "🔒"
    override val summary = "показывает и меняет настройки приватности с подтверждением"
    override val keywords = listOf(
        "приватн", "настройк", "кто видит", "скрой", "2fa", "двухфактор", "последн", "прочитан", "прочтени",
        "исчезающ", "конфиденц", "безопасн", "контакт", "скрыть"
    )

    override fun execute(input: String, context: SkillContext): SkillOutput {
        val lower = input.lowercase()
        val words = lower.split(Regex("\\W+")).filter { it.isNotEmpty() }

        // 1. Прямые команды видимости («скрой», «никому», «контактам»).
        val wantsVisibilityChange = lower.contains("скрой") || lower.contains("скрыть")
            || words.contains("никому") || words.contains("контактам") || words.contains("контактов")
            || (words.contains("всем") && (lower.contains("показ") || lower.contains("приватн")))

        if (wantsVisibilityChange) {
            val visibility = when {
                lower.contains("скрой") || lower.contains("скрыть") || words.contains("никому") -> VisibilityOption.NOBODY
                words.contains("контактам") || words.contains("контактов") -> VisibilityOption.CONTACTS
                else -> VisibilityOption.EVERYONE
            }
            val target = targetName(lower)
            return propose(context, summary = "$target: ${visibility.rawValue.lowercase()}") {
                updated(context, visibility = visibility, lower = lower)
            }
        }

        // 2. Включение 2FA.
        if (lower.contains("2fa") || lower.contains("двухфактор")) {
            if (context.user.privacySettings.twoFactorEnabled) {
                return SkillOutput(
                    text = "Двухфакторная аутентификация уже включена. 🔐",
                    suggestions = listOf("Что ещё умеешь?"))
            }
            return propose(context, summary = "двухфакторная аутентификация включена") {
                context.user.privacySettings.twoFactorEnabled = true
            }
        }

        // 3. Показ текущих настроек.
        return currentSettings(context)
    }

    private fun propose(context: SkillContext, summary: String, apply: () -> Unit): SkillOutput {
        context.pendingConfirmation = PendingConfirmation(summary, apply)
        return SkillOutput(
            text = "Хочешь изменить: $summary?\n\nОтветь «Да, подтверди» — применю, или «Нет» — отменю.",
            suggestions = listOf("Подтвердить", "Отмена")
        )
    }

    private fun currentSettings(context: SkillContext): SkillOutput {
        val s = context.user.privacySettings
        return SkillOutput(
            text = "Текущие настройки приватности:\n\n• Последний визит: ${s.showLastSeen.rawValue}\n• Фото профиля: ${s.showProfilePhoto.rawValue}\n• Био: ${s.showBio.rawValue}\n• Входящие звонки: ${s.allowCallsFrom.rawValue}\n• 2FA: ${if (s.twoFactorEnabled) "включена" else "выключена"}\n• Читает-подтверждения: ${if (s.readReceipts) "включены" else "выключены"}\n• Исчезающие сообщения: ${s.disappearingMessages.rawValue}\n\nСкажи, что изменить: например, «скрой мой последний визит».",
            suggestions = listOf("Скрой мой последний визит", "Покажи контактам моё фото", "Включи 2FA")
        )
    }

    private fun targetName(lower: String): String {
        if (lower.contains("последн") || lower.contains("статус") || lower.contains("онлайн")) return "последний визит"
        if (lower.contains("фото") || lower.contains("аватар")) return "фото профиля"
        if (lower.contains("био")) return "био"
        if (lower.contains("звонк")) return "входящие звонки"
        return "данные профиля"
    }

    private fun updated(context: SkillContext, visibility: VisibilityOption, lower: String) {
        val s = context.user.privacySettings
        var matched = false
        if (lower.contains("последн") || lower.contains("статус") || lower.contains("онлайн")) { s.showLastSeen = visibility; matched = true }
        if (lower.contains("фото") || lower.contains("аватар")) { s.showProfilePhoto = visibility; matched = true }
        if (lower.contains("био")) { s.showBio = visibility; matched = true }
        if (lower.contains("звонк")) { s.allowCallsFrom = visibility; matched = true }
        if (!matched) {
            s.showLastSeen = visibility
            s.showProfilePhoto = visibility
            s.showBio = visibility
            s.allowCallsFrom = visibility
        }
    }
}
