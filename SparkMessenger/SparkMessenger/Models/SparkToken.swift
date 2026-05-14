import Foundation

struct SparkPack: Identifiable, Codable {
    let id: String
    let amount: Int
    let bonus: Int
    let price: Decimal
    let currency: String
    let isPopular: Bool
    let label: String?

    var totalAmount: Int { amount + bonus }

    var priceString: String {
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.currencyCode = currency
        fmt.locale = Locale(identifier: "ru_RU")
        return fmt.string(from: price as NSDecimalNumber) ?? "\(price) \(currency)"
    }

    static let packs: [SparkPack] = [
        SparkPack(id: "spark_100", amount: 100, bonus: 0, price: 99, currency: "RUB", isPopular: false, label: nil),
        SparkPack(id: "spark_300", amount: 300, bonus: 30, price: 249, currency: "RUB", isPopular: false, label: "+10% бонус"),
        SparkPack(id: "spark_600", amount: 600, bonus: 90, price: 449, currency: "RUB", isPopular: true, label: "+15% бонус"),
        SparkPack(id: "spark_1500", amount: 1500, bonus: 375, price: 999, currency: "RUB", isPopular: false, label: "+25% бонус"),
        SparkPack(id: "spark_3500", amount: 3500, bonus: 1050, price: 1999, currency: "RUB", isPopular: false, label: "+30% бонус"),
        SparkPack(id: "spark_8000", amount: 8000, bonus: 3200, price: 3999, currency: "RUB", isPopular: false, label: "Лучшая цена!")
    ]
}

struct SparkTransaction: Identifiable, Codable {
    let id: UUID
    let type: TransactionType
    let amount: Int
    let description: String
    let timestamp: Date
    let balance: Int

    enum TransactionType: String, Codable {
        case purchase = "Пополнение"
        case stickerPack = "Стикерпак"
        case theme = "Тема оформления"
        case premium = "Премиум"
        case gift = "Подарок"
        case refund = "Возврат"

        var icon: String {
            switch self {
            case .purchase: return "plus.circle.fill"
            case .stickerPack: return "face.smiling.fill"
            case .theme: return "paintbrush.fill"
            case .premium: return "star.fill"
            case .gift: return "gift.fill"
            case .refund: return "arrow.uturn.backward.circle.fill"
            }
        }
    }
}
