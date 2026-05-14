import SwiftUI

struct ChatThemePickerView: View {
    let currentTheme: ChatTheme
    let onSelect: (ChatTheme) -> Void
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var themeManager: ThemeManager
    @State private var selected: String

    init(currentTheme: ChatTheme, onSelect: @escaping (ChatTheme) -> Void) {
        self.currentTheme = currentTheme
        self.onSelect = onSelect
        _selected = State(initialValue: currentTheme.id)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    previewSection
                    themesGrid
                }
                .padding()
            }
            .navigationTitle("Тема чата")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Применить") {
                        if let theme = ChatTheme.allThemes.first(where: { $0.id == selected }) {
                            onSelect(theme)
                        }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.large])
    }

    private var previewSection: some View {
        VStack(spacing: 0) {
            if let theme = ChatTheme.allThemes.first(where: { $0.id == selected }) {
                ZStack {
                    themeBackground(theme)
                    VStack(spacing: 8) {
                        previewBubble("Привет! Как дела?", isFromMe: false, theme: theme)
                        previewBubble("Отлично! Тестирую тему 🎨", isFromMe: true, theme: theme)
                        previewBubble("Красиво выглядит! ✨", isFromMe: false, theme: theme)
                    }
                    .padding()
                }
                .frame(height: 200)
                .cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(.systemGray4), lineWidth: 1))
            }
        }
    }

    private func themeBackground(_ theme: ChatTheme) -> some View {
        Group {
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
                Color(.systemGroupedBackground)
            }
        }
    }

    private func previewBubble(_ text: String, isFromMe: Bool, theme: ChatTheme) -> some View {
        HStack {
            if isFromMe { Spacer() }
            Text(text)
                .font(.system(size: 13))
                .foregroundColor(Color(hex: isFromMe ? theme.textColorSent : theme.textColorReceived))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(hex: isFromMe ? theme.bubbleColorSent : theme.bubbleColorReceived))
                .cornerRadius(14)
            if !isFromMe { Spacer() }
        }
    }

    private var themesGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 16) {
            ForEach(ChatTheme.allThemes) { theme in
                ThemeCard(theme: theme, isSelected: selected == theme.id) {
                    withAnimation(.spring(response: 0.3)) {
                        selected = theme.id
                    }
                }
            }
        }
    }
}

struct ThemeCard: View {
    let theme: ChatTheme
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                ZStack {
                    themePreview
                        .frame(height: 80)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isSelected ? Color(hex: "6C63FF") : Color.clear, lineWidth: 3)
                        )

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(Color(hex: "6C63FF"))
                            .background(Circle().fill(.white).frame(width: 20, height: 20))
                    }

                    if theme.sparkCost > 0 {
                        VStack {
                            HStack {
                                Spacer()
                                SparkBadge(amount: theme.sparkCost)
                            }
                            Spacer()
                        }
                        .padding(6)
                    }
                }

                Text(theme.name)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(isSelected ? Color(hex: "6C63FF") : .primary)
            }
        }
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

struct SparkBadge: View {
    let amount: Int

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "bolt.fill")
                .font(.system(size: 8, weight: .bold))
            Text("\(amount)")
                .font(.system(size: 9, weight: .bold))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(Color(hex: "6C63FF"))
        .cornerRadius(8)
    }
}
