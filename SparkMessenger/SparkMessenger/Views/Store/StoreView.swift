import SwiftUI

struct StoreView: View {
    @StateObject private var viewModel = StoreViewModel()
    @State private var selectedTab: StoreTab = .stickers
    @EnvironmentObject var themeManager: ThemeManager

    enum StoreTab: String, CaseIterable {
        case stickers = "Стикеры"
        case themes = "Темы"
        case premium = "Премиум"
        case sparks = "Spark"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                sparkBalanceHeader
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Color(.systemBackground))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(StoreTab.allCases, id: \.self) { tab in
                            StoreTabButton(title: tab.rawValue, isSelected: selectedTab == tab) {
                                withAnimation(.spring(response: 0.3)) {
                                    selectedTab = tab
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }
                .background(Color(.systemBackground))

                Divider()

                ScrollView {
                    switch selectedTab {
                    case .stickers:
                        StickersStoreView(viewModel: viewModel)
                            .transition(.opacity)
                    case .themes:
                        ThemesStoreView(viewModel: viewModel)
                            .transition(.opacity)
                    case .premium:
                        PremiumStoreView(viewModel: viewModel)
                            .transition(.opacity)
                    case .sparks:
                        SparkShopView(viewModel: viewModel)
                            .transition(.opacity)
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: selectedTab)
            }
            .navigationTitle("Магазин")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var sparkBalanceHeader: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    .frame(width: 40, height: 40)
                Image(systemName: "bolt.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Баланс Spark")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                Text("\(viewModel.sparkBalance) Spark")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(Color(hex: "6C63FF"))
            }

            Spacer()

            Button(action: { viewModel.showSparkShop() }) {
                Text("Пополнить")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color(hex: "6C63FF"))
                    .cornerRadius(20)
            }
        }
    }
}

struct StoreTabButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(isSelected ? .white : .secondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    isSelected
                    ? AnyView(LinearGradient(
                        colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                        startPoint: .leading, endPoint: .trailing
                    ))
                    : AnyView(Color(.systemGray6))
                )
                .cornerRadius(20)
        }
    }
}

// MARK: - Stickers Store
struct StickersStoreView: View {
    @ObservedObject var viewModel: StoreViewModel

    var body: some View {
        LazyVStack(spacing: 16) {
            ForEach(StickerPack.previews) { pack in
                StickerPackCard(pack: pack, onPurchase: {
                    viewModel.purchaseStickerPack(pack)
                })
            }
        }
        .padding(16)
    }
}

struct StickerPackCard: View {
    let pack: StickerPack
    let onPurchase: () -> Void
    @State private var isExpanded = false
    @State private var purchaseAnimation = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(LinearGradient(
                            colors: [Color(hex: "6C63FF").opacity(0.1), Color(hex: "3B82F6").opacity(0.1)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ))
                        .frame(width: 64, height: 64)
                    Text(pack.stickers.first?.emoji ?? "😊")
                        .font(.system(size: 36))
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(pack.name)
                            .font(.system(size: 16, weight: .semibold))
                        if pack.isAnimated {
                            Text("Аним.")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color(hex: "FF6B6B"))
                                .cornerRadius(8)
                        }
                    }

                    Text(pack.description)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .lineLimit(1)

                    HStack(spacing: 8) {
                        HStack(spacing: 3) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 11))
                                .foregroundColor(.yellow)
                            Text(String(format: "%.1f", pack.rating))
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        Text("·")
                            .foregroundColor(.secondary)
                        Text("\(pack.downloads / 1000)K загр.")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                if pack.isOwned {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 26))
                        .foregroundColor(Color(hex: "2ECC71"))
                } else {
                    Button(action: onPurchase) {
                        HStack(spacing: 4) {
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text("\(pack.sparkCost == 0 ? "Бесп." : "\(pack.sparkCost)")")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            pack.sparkCost == 0
                            ? Color(hex: "2ECC71")
                            : Color(hex: "6C63FF")
                        )
                        .cornerRadius(20)
                        .scaleEffect(purchaseAnimation ? 0.95 : 1.0)
                    }
                }
            }
            .padding(16)

            if isExpanded {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 8) {
                    ForEach(pack.stickers.prefix(12)) { sticker in
                        Text(sticker.emoji)
                            .font(.system(size: 28))
                            .frame(width: 44, height: 44)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Button(action: { withAnimation(.spring(response: 0.35)) { isExpanded.toggle() } }) {
                HStack(spacing: 4) {
                    Text(isExpanded ? "Скрыть" : "Предпросмотр")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color(.systemGray6))
            }
            .buttonStyle(PlainButtonStyle())
        }
        .background(Color(.systemBackground))
        .cornerRadius(18)
        .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
    }
}

// MARK: - Themes Store
struct ThemesStoreView: View {
    @ObservedObject var viewModel: StoreViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Темы оформления чата")
                .font(.system(size: 20, weight: .bold))
                .padding(.horizontal, 16)
                .padding(.top, 16)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 16) {
                ForEach(ChatTheme.allThemes) { theme in
                    ThemeStoreCard(theme: theme, onPurchase: {
                        viewModel.purchaseTheme(theme)
                    })
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

struct ThemeStoreCard: View {
    let theme: ChatTheme
    let onPurchase: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                themePreview
                    .frame(height: 120)

                if theme.sparkCost > 0 {
                    SparkBadge(amount: theme.sparkCost)
                        .padding(8)
                } else {
                    Text("Бесплатно")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(hex: "2ECC71"))
                        .cornerRadius(10)
                        .padding(8)
                }
            }

            HStack {
                Text(theme.name)
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
                if theme.sparkCost == 0 {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(Color(hex: "2ECC71"))
                } else {
                    Button(action: onPurchase) {
                        Text("Купить")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Color(hex: "6C63FF"))
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
    }

    @ViewBuilder
    private var themePreview: some View {
        switch theme.backgroundType {
        case .solid(let color):
            Color(hex: color)
        case .gradient(let colors, _):
            LinearGradient(
                colors: colors.map { Color(hex: $0) },
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        default:
            Color(.systemGray5)
        }
    }
}

// MARK: - Premium Store
struct PremiumStoreView: View {
    @ObservedObject var viewModel: StoreViewModel

    var body: some View {
        VStack(spacing: 24) {
            premiumHeader
                .padding(.horizontal, 16)
                .padding(.top, 16)

            featuresList
                .padding(.horizontal, 16)

            plansSection
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
        }
    }

    private var premiumHeader: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [Color(hex: "FFD700"), Color(hex: "FFA500")],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    .frame(width: 72, height: 72)
                    .shadow(color: Color(hex: "FFD700").opacity(0.4), radius: 16)
                Image(systemName: "crown.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.white)
            }

            Text("Spark Premium")
                .font(.system(size: 26, weight: .bold))
            Text("Откройте все возможности мессенджера")
                .font(.system(size: 15))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private var featuresList: some View {
        VStack(spacing: 12) {
            ForEach(PremiumFeature.allFeatures, id: \.title) { feature in
                HStack(spacing: 14) {
                    Circle()
                        .fill(Color(hex: "6C63FF").opacity(0.12))
                        .frame(width: 44, height: 44)
                        .overlay(
                            Image(systemName: feature.icon)
                                .font(.system(size: 18))
                                .foregroundColor(Color(hex: "6C63FF"))
                        )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(feature.title)
                            .font(.system(size: 15, weight: .semibold))
                        Text(feature.description)
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(Color(hex: "2ECC71"))
                }
                .padding(14)
                .background(Color(.systemBackground))
                .cornerRadius(14)
            }
        }
    }

    private var plansSection: some View {
        VStack(spacing: 12) {
            Text("Выберите план")
                .font(.system(size: 18, weight: .bold))
                .frame(maxWidth: .infinity, alignment: .leading)

            ForEach(PremiumPlan.plans) { plan in
                PremiumPlanCard(plan: plan, onPurchase: {
                    viewModel.purchasePremium(plan)
                })
            }
        }
    }
}

struct PremiumPlanCard: View {
    let plan: PremiumPlan
    let onPurchase: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(plan.name)
                        .font(.system(size: 16, weight: .semibold))
                    if plan.isPopular {
                        Text("Популярный")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color(hex: "FF6B6B"))
                            .cornerRadius(8)
                    }
                }
                Text(plan.duration.rawValue)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button(action: onPurchase) {
                HStack(spacing: 5) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 12, weight: .bold))
                    Text("\(plan.sparkCost)")
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(
                    LinearGradient(
                        colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                        startPoint: .leading, endPoint: .trailing
                    )
                )
                .cornerRadius(22)
                .shadow(color: Color(hex: "6C63FF").opacity(0.3), radius: 8, y: 3)
            }
        }
        .padding(16)
        .background(
            plan.isPopular
            ? AnyView(LinearGradient(
                colors: [Color(hex: "6C63FF").opacity(0.08), Color(hex: "3B82F6").opacity(0.05)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ))
            : AnyView(Color(.systemBackground))
        )
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(plan.isPopular ? Color(hex: "6C63FF").opacity(0.3) : Color(.systemGray5), lineWidth: 1)
        )
    }
}

// MARK: - Spark Shop
struct SparkShopView: View {
    @ObservedObject var viewModel: StoreViewModel
    @State private var selectedPack: SparkPack?
    @State private var showPurchaseConfirm = false

    var body: some View {
        VStack(spacing: 24) {
            sparkHeader
                .padding(.horizontal, 16)
                .padding(.top, 16)

            packGrid
                .padding(.horizontal, 16)

            transactionHistory
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
        }
        .alert("Купить Spark?", isPresented: $showPurchaseConfirm) {
            Button("Купить") {
                if let pack = selectedPack { viewModel.buySparkPack(pack) }
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            if let pack = selectedPack {
                Text("Вы получите \(pack.totalAmount) Spark за \(pack.priceString)")
            }
        }
    }

    private var sparkHeader: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    .frame(width: 80, height: 80)
                    .shadow(color: Color(hex: "6C63FF").opacity(0.4), radius: 20)
                Image(systemName: "bolt.fill")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(.white)
            }

            VStack(spacing: 4) {
                Text("Spark — внутренняя валюта")
                    .font(.system(size: 20, weight: .bold))
                Text("Используйте для покупки стикеров,\nтем и Premium-функций")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                        .foregroundColor(Color(hex: "6C63FF"))
                    Text("Ваш баланс: \(viewModel.sparkBalance) Spark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Color(hex: "6C63FF"))
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color(hex: "6C63FF").opacity(0.1))
                .cornerRadius(20)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var packGrid: some View {
        VStack(spacing: 12) {
            Text("Выберите пакет")
                .font(.system(size: 18, weight: .bold))
                .frame(maxWidth: .infinity, alignment: .leading)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                ForEach(SparkPack.packs) { pack in
                    SparkPackCard(pack: pack) {
                        selectedPack = pack
                        showPurchaseConfirm = true
                    }
                }
            }
        }
    }

    private var transactionHistory: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("История операций")
                .font(.system(size: 18, weight: .bold))

            ForEach(viewModel.transactions) { tx in
                HStack(spacing: 12) {
                    Circle()
                        .fill(tx.amount > 0 ? Color(hex: "2ECC71").opacity(0.1) : Color(hex: "FF6B6B").opacity(0.1))
                        .frame(width: 40, height: 40)
                        .overlay(
                            Image(systemName: tx.type.icon)
                                .font(.system(size: 16))
                                .foregroundColor(tx.amount > 0 ? Color(hex: "2ECC71") : Color(hex: "FF6B6B"))
                        )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tx.description)
                            .font(.system(size: 14, weight: .medium))
                        Text(tx.timestamp.chatTimeString)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Text("\(tx.amount > 0 ? "+" : "")\(tx.amount)")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(tx.amount > 0 ? Color(hex: "2ECC71") : Color(hex: "FF6B6B"))
                }
            }

            if viewModel.transactions.isEmpty {
                Text("История операций пуста")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
    }
}

struct SparkPackCard: View {
    let pack: SparkPack
    let onBuy: () -> Void
    @State private var tapped = false

    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.25)) { tapped = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.spring(response: 0.25)) { tapped = false }
                onBuy()
            }
        }) {
            VStack(spacing: 10) {
                if pack.isPopular {
                    Text("Популярный")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color(hex: "FF6B6B"))
                        .cornerRadius(10)
                }

                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(Color(hex: "FFD700"))
                    Text("\(pack.totalAmount)")
                        .font(.system(size: 24, weight: .bold))
                }

                if pack.bonus > 0 {
                    Text("+\(pack.bonus) бонус")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color(hex: "2ECC71"))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color(hex: "2ECC71").opacity(0.12))
                        .cornerRadius(8)
                }

                Text(pack.priceString)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Color(hex: "6C63FF"))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, 8)
            .background(
                pack.isPopular
                ? AnyView(LinearGradient(
                    colors: [Color(hex: "6C63FF").opacity(0.1), Color(hex: "3B82F6").opacity(0.07)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))
                : AnyView(Color(.systemBackground))
            )
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(pack.isPopular ? Color(hex: "6C63FF").opacity(0.3) : Color(.systemGray5), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 4, y: 1)
            .scaleEffect(tapped ? 0.95 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
