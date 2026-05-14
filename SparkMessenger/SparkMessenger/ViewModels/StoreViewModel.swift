import Foundation
import SwiftUI
import Combine

@MainActor
class StoreViewModel: ObservableObject {
    @Published var sparkBalance: Int = 250
    @Published var transactions: [SparkTransaction] = []
    @Published var ownedStickerPacks: Set<String> = ["sp_vibes"]
    @Published var ownedThemes: Set<String> = ["default"]
    @Published var showInsufficientFunds = false
    @Published var purchaseSuccess: String?

    init() {
        loadMockTransactions()
    }

    func buySparkPack(_ pack: SparkPack) {
        sparkBalance += pack.totalAmount
        let tx = SparkTransaction(
            id: UUID(),
            type: .purchase,
            amount: pack.totalAmount,
            description: "Куплено \(pack.totalAmount) Spark",
            timestamp: Date(),
            balance: sparkBalance
        )
        transactions.insert(tx, at: 0)
        triggerPurchaseSuccess("✨ +\(pack.totalAmount) Spark добавлено!")
    }

    func purchaseStickerPack(_ pack: StickerPack) {
        guard pack.sparkCost == 0 || sparkBalance >= pack.sparkCost else {
            showInsufficientFunds = true
            return
        }
        sparkBalance -= pack.sparkCost
        ownedStickerPacks.insert(pack.id)
        let tx = SparkTransaction(
            id: UUID(),
            type: .stickerPack,
            amount: -pack.sparkCost,
            description: "Стикерпак «\(pack.name)»",
            timestamp: Date(),
            balance: sparkBalance
        )
        transactions.insert(tx, at: 0)
        if pack.sparkCost > 0 {
            triggerPurchaseSuccess("🎉 Стикерпак «\(pack.name)» добавлен!")
        }
    }

    func purchaseTheme(_ theme: ChatTheme) {
        guard theme.sparkCost == 0 || sparkBalance >= theme.sparkCost else {
            showInsufficientFunds = true
            return
        }
        sparkBalance -= theme.sparkCost
        ownedThemes.insert(theme.id)
        if theme.sparkCost > 0 {
            let tx = SparkTransaction(
                id: UUID(),
                type: .theme,
                amount: -theme.sparkCost,
                description: "Тема «\(theme.name)»",
                timestamp: Date(),
                balance: sparkBalance
            )
            transactions.insert(tx, at: 0)
            triggerPurchaseSuccess("🎨 Тема «\(theme.name)» активирована!")
        }
    }

    func purchasePremium(_ plan: PremiumPlan) {
        guard sparkBalance >= plan.sparkCost else {
            showInsufficientFunds = true
            return
        }
        sparkBalance -= plan.sparkCost
        let tx = SparkTransaction(
            id: UUID(),
            type: .premium,
            amount: -plan.sparkCost,
            description: "Premium (\(plan.duration.rawValue))",
            timestamp: Date(),
            balance: sparkBalance
        )
        transactions.insert(tx, at: 0)
        triggerPurchaseSuccess("⭐️ Spark Premium активирован на \(plan.duration.rawValue)!")
    }

    func showSparkShop() {}

    private func triggerPurchaseSuccess(_ msg: String) {
        purchaseSuccess = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            self?.purchaseSuccess = nil
        }
    }

    private func loadMockTransactions() {
        transactions = [
            SparkTransaction(id: UUID(), type: .purchase, amount: 300, description: "Пополнение баланса", timestamp: Date().addingTimeInterval(-86400), balance: 300),
            SparkTransaction(id: UUID(), type: .stickerPack, amount: -80, description: "Стикерпак «Neon Cats»", timestamp: Date().addingTimeInterval(-72000), balance: 220),
            SparkTransaction(id: UUID(), type: .theme, amount: -50, description: "Тема «Полночь»", timestamp: Date().addingTimeInterval(-36000), balance: 170),
            SparkTransaction(id: UUID(), type: .gift, amount: 100, description: "Подарок от друга", timestamp: Date().addingTimeInterval(-3600), balance: 270),
        ]
        sparkBalance = 250
    }
}
