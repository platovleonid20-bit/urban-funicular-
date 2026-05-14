import Foundation
import SwiftUI
import Combine

@MainActor
class AuthViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var errorMessage: String?
    @Published var isLoading = false

    private let encryptionService = EncryptionService.shared

    init() {
        loadSavedSession()
    }

    func login(phone: String, password: String) async {
        errorMessage = nil
        do {
            let user = try await mockLogin(phone: phone, password: password)
            currentUser = user
            isAuthenticated = true
            saveSession(user: user)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func register(displayName: String, phone: String, password: String) async {
        errorMessage = nil
        do {
            let keyPair = encryptionService.generateKeyPair()
            let user = User(
                id: UUID(),
                username: phone.replacingOccurrences(of: " ", with: "")
                             .replacingOccurrences(of: "+", with: "")
                             .replacingOccurrences(of: "-", with: ""),
                displayName: displayName,
                avatarURL: nil,
                bio: "",
                phoneNumber: phone,
                isOnline: true,
                lastSeen: Date(),
                sparkBalance: 100,
                isPremium: false,
                premiumExpiry: nil,
                publicKey: keyPair.publicKey,
                privacySettings: .default
            )
            try await Task.sleep(nanoseconds: 800_000_000)
            currentUser = user
            isAuthenticated = true
            saveSession(user: user)
        } catch {
            errorMessage = "Ошибка при регистрации"
        }
    }

    func logout() {
        isAuthenticated = false
        currentUser = nil
        UserDefaults.standard.removeObject(forKey: "saved_user")
    }

    func updateUser(_ user: User) {
        currentUser = user
        saveSession(user: user)
    }

    private func mockLogin(phone: String, password: String) async throws -> User {
        try await Task.sleep(nanoseconds: 800_000_000)
        guard !phone.isEmpty, password.count >= 6 else {
            throw AuthError.invalidCredentials
        }
        return User.preview
    }

    private func loadSavedSession() {
        if let data = UserDefaults.standard.data(forKey: "saved_user"),
           let user = try? JSONDecoder().decode(User.self, from: data) {
            currentUser = user
            isAuthenticated = true
        }
    }

    private func saveSession(user: User) {
        if let data = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(data, forKey: "saved_user")
        }
    }
}

enum AuthError: LocalizedError {
    case invalidCredentials
    case networkError
    case userAlreadyExists

    var errorDescription: String? {
        switch self {
        case .invalidCredentials: return "Неверный номер телефона или пароль"
        case .networkError: return "Ошибка сети. Проверьте подключение"
        case .userAlreadyExists: return "Пользователь с таким номером уже существует"
        }
    }
}
