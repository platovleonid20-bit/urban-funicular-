package com.sparkmessenger.jarvis.skills

import com.sparkmessenger.jarvis.JarvisSkill
import com.sparkmessenger.jarvis.SkillContext
import com.sparkmessenger.jarvis.SkillOutput

/**
 * sticker.suggest — стикеры и эмодзи под настроение или повод.
 */
class StickerSuggestSkill : JarvisSkill {
    override val id = "sticker.suggest"
    override val title = "Стикеры по настроению"
    override val icon = "😊"
    override val summary = "подбирает стикеры и эмодзи под настроение или повод"
    override val keywords = listOf("стикер", "эмодзи", "смайл", "настроение", "мем")

    override fun execute(input: String, context: SkillContext): SkillOutput {
        val lower = input.lowercase()

        if (lower.contains("поздрав") || lower.contains("ура") || lower.contains("победа")) {
            return SkillOutput(
                text = "Повод! 🎉 Подойдут:\n\n🎉 «Праздник к нам пришёл» — хлопушка и конфетти\n🏆 «Spark Champions» — кубок и медаль\n🥳 «Neon Party» — неоновая вечеринка\n\nВсе три — в базовом наборе.",
                suggestions = listOf("Открыть магазин стикеров", "Другой повод")
            )
        }
        if (lower.contains("груст") || lower.contains("плох") || lower.contains("устал") || lower.contains("печал")) {
            return SkillOutput(
                text = "Поддержу 🫂\n\n🥺 «Soft Feelings» — объятия\n💙 «Blue Mood» — спокойствие\n🐻 «Huggy Bear» — медвежонок\n\nВсё бесплатно, отправлю в любой чат.",
                suggestions = listOf("Открыть магазин стикеров", "Другой повод")
            )
        }
        if (lower.contains("зол") || lower.contains("бесит") || lower.contains("злюс") || lower.contains("раздража")) {
            return SkillOutput(
                text = "Выпусти пар 😤\n\n😤 «Steam» — пар из ушей\n🔥 «On Fire» — злость\n🙄 «Facepalm» — скепсис\n\nА если хочется разрядить обстановку — есть ироничные «Soft Feelings».",
                suggestions = listOf("Открыть магазин стикеров", "Другой повод")
            )
        }
        if (lower.contains("ирония") || lower.contains("сарказм") || lower.contains("ёжик") || lower.contains("ежик")) {
            return SkillOutput(
                text = "Ироничный набор:\n\n🙃 «Flipped» — перевёрнутый смайл\n😏 «Smirk» — усмешка\n🤡 «Joker» — клоун\n\nОсторожно: дозируй, чтобы не обидеть 😉",
                suggestions = listOf("Открыть магазин стикеров", "Другой повод")
            )
        }
        if (lower.contains("радост") || lower.contains("весел") || lower.contains("хорош") || lower.contains("смешн") || lower.contains("счасть")) {
            return SkillOutput(
                text = "Отличное настроение 😎\n\n😎 «Spark Vibes» — бесплатно, уже у тебя\n😄 «Laugh Out Loud» — хохот\n🐱 «Neon Cats» — 80 Spark\n🎌 «Anime Moods» — 120 Spark",
                suggestions = listOf("Открыть магазин стикеров", "Другой повод")
            )
        }
        return SkillOutput(
            text = "Универсальный набор:\n\n😎 «Spark Vibes» — бесплатно, уже у тебя\n🐱 «Neon Cats» — 80 Spark\n🎌 «Anime Moods» — 120 Spark\n\nКакое настроение? Подберу точнее.",
            suggestions = listOf("Радостное", "Грустное", "Открыть магазин стикеров")
        )
    }
}
