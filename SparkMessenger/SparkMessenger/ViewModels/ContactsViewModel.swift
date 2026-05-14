import Foundation

@MainActor
class ContactsViewModel: ObservableObject {
    @Published var contacts: [User] = []

    init() {
        loadMockContacts()
    }

    private func loadMockContacts() {
        let names = [
            ("Alex Johnson", "alex_j", true, false),
            ("Anna Smirnova", "anna_sm", false, true),
            ("Bob Williams", "bob_w", true, false),
            ("Diana Prince", "diana_p", false, false),
            ("Elena Volkova", "elena_v", true, true),
            ("Fedor Sidorov", "fedor_s", false, false),
            ("Galina Ivanova", "galina_i", true, false),
            ("Ivan Petrov", "ivan_p", false, false),
            ("Julia Kozlova", "julia_k", true, true),
            ("Kirill Morozov", "kirill_m", false, false),
            ("Lena Novikova", "lena_n", true, false),
            ("Maxim Sokolov", "maxim_s", false, false),
        ]
        contacts = names.map { name, username, isOnline, isPremium in
            User(
                id: UUID(), username: username, displayName: name,
                avatarURL: nil, bio: "Привет! Я использую SparkMessenger",
                phoneNumber: "+7 999 \(Int.random(in: 100...999))-\(Int.random(in: 10...99))-\(Int.random(in: 10...99))",
                isOnline: isOnline, lastSeen: Date().addingTimeInterval(-Double.random(in: 0...7200)),
                sparkBalance: Int.random(in: 0...500), isPremium: isPremium,
                premiumExpiry: isPremium ? Date().addingTimeInterval(86400 * 30) : nil,
                publicKey: "mock_key_\(username)", privacySettings: .default
            )
        }
    }
}
