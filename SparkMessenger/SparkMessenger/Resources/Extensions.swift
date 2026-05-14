import SwiftUI

// MARK: - Color from Hex
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}

// MARK: - Date Formatting
extension Date {
    var chatTimeString: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(self) {
            return formatted(.dateTime.hour().minute())
        } else if calendar.isDateInYesterday(self) {
            return "Вчера"
        } else if calendar.isDate(self, equalTo: Date(), toGranularity: .weekOfYear) {
            return formatted(.dateTime.weekday(.wide))
        } else {
            return formatted(.dateTime.day().month())
        }
    }

    var messageTimeString: String {
        formatted(.dateTime.hour().minute())
    }
}

// MARK: - View Modifiers
extension View {
    func sparkCardStyle() -> some View {
        self
            .background(Color(.systemBackground))
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
    }

    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

// MARK: - Gradient Linear
extension LinearGradient {
    static var sparkPrimary: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }
}
