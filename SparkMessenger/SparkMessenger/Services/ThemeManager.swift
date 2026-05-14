import SwiftUI
import Combine

final class ThemeManager: ObservableObject {
    @Published var selectedScheme: ColorSchemeOption = .system {
        didSet { UserDefaults.standard.set(selectedScheme.rawValue, forKey: "color_scheme") }
    }
    @Published var accentHex: String = "6C63FF" {
        didSet { UserDefaults.standard.set(accentHex, forKey: "accent_color") }
    }

    enum ColorSchemeOption: String, CaseIterable {
        case system, light, dark
    }

    static let accentColors: [(String, String)] = [
        ("Фиолетовый", "6C63FF"),
        ("Синий", "3B82F6"),
        ("Розовый", "E91E8C"),
        ("Зелёный", "2ECC71"),
        ("Оранжевый", "FF9800"),
        ("Красный", "FF3B30")
    ]

    var colorScheme: ColorScheme? {
        switch selectedScheme {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var accentColor: Color { Color(hex: accentHex) }

    init() {
        if let saved = UserDefaults.standard.string(forKey: "color_scheme"),
           let option = ColorSchemeOption(rawValue: saved) {
            selectedScheme = option
        }
        if let saved = UserDefaults.standard.string(forKey: "accent_color") {
            accentHex = saved
        }
    }

    func setAccentColor(_ hex: String) {
        accentHex = hex
    }
}
