import Foundation

/// sticker.suggest — стикеры и эмодзи под настроение или повод.
@MainActor
final class StickerSuggestSkill: JarvisSkill {
    var id: String { "sticker.suggest" }
    var title: String { "Стикеры по настроению" }
    var icon: String { "face.smiling.fill" }
    var summary: String { "подбирает стикеры и эмодзи под настроение или повод" }
    var keywords: [String] { ["стикер", "эмодзи", "смайл", "настроение", "мем"] }

    func execute(_ input: String, context: SkillContext) -> SkillOutput {
        let lower = input.lowercased()

        if lower.contains("поздрав") || lower.contains("ура") || lower.contains("победа") {
            return SkillOutput(
                text: "Повод! 🎉 Подойдут:\n\n🎉 «Праздник к нам пришёл» — хлопушка и конфетти\n🏆 «Spark Champions» — кубок и медаль\n🥳 «Neon Party» — неоновая вечеринка\n\nВсе три — в базовом наборе.",
                suggestions: ["Открыть магазин стикеров", "Другой повод"]
            )
        }
        if lower.contains("груст") || lower.contains("плох") || lower.contains("устал") || lower.contains("печал") {
            return SkillOutput(
                text: "Поддержу 🫂\n\n🥺 «Soft Feelings» — объятия\n💙 «Blue Mood» — спокойствие\n🐻 «Huggy Bear» — медвежонок\n\nВсё бесплатно, отправлю в любой чат.",
                suggestions: ["Открыть магазин стикеров", "Другой повод"]
            )
        }
        if lower.contains("зол") || lower.contains("бесит") || lower.contains("злюс") || lower.contains("раздража") {
            return SkillOutput(
                text: "Выпусти пар 😤\n\n😤 «Steam» — пар из ушей\n🔥 «On Fire» — злость\n🙄 «Facepalm» — скепсис\n\nА если хочется разрядить обстановку — есть ироничные «Soft Feelings».",
                suggestions: ["Открыть магазин стикеров", "Другой повод"]
            )
        }
        if lower.contains("любл") || lower.contains("любов") || lower.contains("влюб") || lower.contains("нрав") {
            return SkillOutput(
                text: "Тёплая тема ❤️\n\n❤️ «Heart Beat» — сердечки\n😍 «Spark Love» — влюблённые\n💌 «Love Notes» — записки\n\nОтправь «Spark Love» в нужный чат — точно оценит.",
                suggestions: ["Открыть магазин стикеров", "Другой повод"]
            )
        }
        if lower.contains("сарказм") || lower.contains("ирония") || lower.contains("подкол") {
            return SkillOutput(
                text: "Сарказм — наш конёк 🙃\n\n🙃 «Upside» — перевёрнутый смайл\n😏 «Smirk» — усмешка\n🤡 «Joker» — клоун\n\nОсторожно: дозируй, чтобы не обидеть 😉",
                suggestions: ["Открыть магазин стикеров", "Другой повод"]
            )
        }
        if lower.contains("радост") || lower.contains("весел") || lower.contains("хорош") || lower.contains("смешн") || lower.contains("счасть") {
            return SkillOutput(
                text: "Отличное настроение 😎\n\n😎 «Spark Vibes» — бесплатно, уже у тебя\n😄 «Laugh Out Loud» — хохот\n🐱 «Neon Cats» — 80 Spark\n🎌 «Anime Moods» — 120 Spark",
                suggestions: ["Открыть магазин стикеров", "Другой повод"]
            )
        }
        return SkillOutput(
            text: "Универсальный набор:\n\n😎 «Spark Vibes» — бесплатно, уже у тебя\n🐱 «Neon Cats» — 80 Spark\n🎌 «Anime Moods» — 120 Spark\n\nКакое настроение? Подберу точнее.",
            suggestions: ["Радостное", "Грустное", "Открыть магазин стикеров"]
        )
    }
}
