import Foundation

struct StickerPack: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let author: String
    let description: String
    let previewURL: String
    let stickers: [Sticker]
    let isAnimated: Bool
    let sparkCost: Int
    let isOwned: Bool
    let category: StickerCategory
    let rating: Double
    let downloads: Int

    enum StickerCategory: String, Codable, CaseIterable {
        case emotions = "Эмоции"
        case animals = "Животные"
        case food = "Еда"
        case travel = "Путешествия"
        case memes = "Мемы"
        case art = "Арт"
        case anime = "Аниме"
        case exclusive = "Эксклюзив"

        var icon: String {
            switch self {
            case .emotions: return "face.smiling"
            case .animals: return "hare"
            case .food: return "fork.knife"
            case .travel: return "airplane"
            case .memes: return "theatermasks"
            case .art: return "paintpalette"
            case .anime: return "star.circle"
            case .exclusive: return "crown"
            }
        }
    }

    static let previews: [StickerPack] = [
        StickerPack(
            id: "sp_vibes", name: "Spark Vibes", author: "SparkTeam",
            description: "Официальный пак стикеров Spark Messenger",
            previewURL: "", stickers: Sticker.mockStickers,
            isAnimated: false, sparkCost: 0, isOwned: true,
            category: .emotions, rating: 4.9, downloads: 125000
        ),
        StickerPack(
            id: "sp_neon_cats", name: "Neon Cats", author: "PixelArt",
            description: "Неоновые коты на любой случай",
            previewURL: "", stickers: Sticker.mockStickers,
            isAnimated: true, sparkCost: 80, isOwned: false,
            category: .animals, rating: 4.7, downloads: 45000
        ),
        StickerPack(
            id: "sp_anime_moods", name: "Anime Moods", author: "OtakuStudio",
            description: "Аниме-стикеры для всех настроений",
            previewURL: "", stickers: Sticker.mockStickers,
            isAnimated: true, sparkCost: 120, isOwned: false,
            category: .anime, rating: 4.8, downloads: 89000
        ),
        StickerPack(
            id: "sp_foodie", name: "Foodie Love", author: "TastyGraphics",
            description: "Стикеры для гурманов",
            previewURL: "", stickers: Sticker.mockStickers,
            isAnimated: false, sparkCost: 60, isOwned: false,
            category: .food, rating: 4.5, downloads: 31000
        ),
        StickerPack(
            id: "sp_exclusive_galaxy", name: "Galaxy Dreams", author: "SparkExclusive",
            description: "Эксклюзивный анимированный пак",
            previewURL: "", stickers: Sticker.mockStickers,
            isAnimated: true, sparkCost: 200, isOwned: false,
            category: .exclusive, rating: 5.0, downloads: 12000
        )
    ]
}

struct Sticker: Identifiable, Codable, Equatable {
    let id: String
    let packId: String
    let emoji: String
    let imageURL: String
    let isAnimated: Bool

    static let mockStickers: [Sticker] = (0..<12).map { i in
        Sticker(id: "s_\(i)", packId: "mock", emoji: ["😀","😂","❤️","🔥","✨","😎","🥳","🤩","💯","🙌","🎉","💪"][i % 12], imageURL: "", isAnimated: false)
    }
}

struct PremiumPlan: Identifiable {
    let id: String
    let name: String
    let duration: PremiumDuration
    let sparkCost: Int
    let features: [PremiumFeature]
    let isPopular: Bool

    enum PremiumDuration: String {
        case monthly = "1 месяц"
        case quarterly = "3 месяца"
        case yearly = "1 год"
    }

    static let plans: [PremiumPlan] = [
        PremiumPlan(
            id: "prem_monthly",
            name: "Месячный",
            duration: .monthly,
            sparkCost: 300,
            features: PremiumFeature.allFeatures,
            isPopular: false
        ),
        PremiumPlan(
            id: "prem_quarterly",
            name: "Квартальный",
            duration: .quarterly,
            sparkCost: 750,
            features: PremiumFeature.allFeatures,
            isPopular: true
        ),
        PremiumPlan(
            id: "prem_yearly",
            name: "Годовой",
            duration: .yearly,
            sparkCost: 2500,
            features: PremiumFeature.allFeatures,
            isPopular: false
        )
    ]
}

struct PremiumFeature {
    let icon: String
    let title: String
    let description: String

    static let allFeatures: [PremiumFeature] = [
        PremiumFeature(icon: "person.3.fill", title: "Группы до 10 000 чел.", description: "Увеличенный лимит участников в группах"),
        PremiumFeature(icon: "shield.fill", title: "Улучшенная безопасность", description: "Двойное шифрование и защита от скриншотов"),
        PremiumFeature(icon: "sparkles", title: "Эффекты звонков", description: "Эксклюзивные фоны и эффекты для видеозвонков"),
        PremiumFeature(icon: "star.fill", title: "Значок Premium", description: "Уникальный значок в профиле"),
        PremiumFeature(icon: "arrow.up.circle.fill", title: "Файлы до 4 ГБ", description: "Отправка больших файлов"),
        PremiumFeature(icon: "waveform", title: "Jarvis Pro", description: "Расширенные возможности голосового помощника"),
        PremiumFeature(icon: "translate", title: "Перевод сообщений", description: "Автоперевод на 50+ языков"),
        PremiumFeature(icon: "clock.fill", title: "История навсегда", description: "Безлимитное хранение истории сообщений")
    ]
}
