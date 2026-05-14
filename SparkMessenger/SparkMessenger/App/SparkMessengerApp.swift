import SwiftUI

@main
struct SparkMessengerApp: App {
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var themeManager = ThemeManager()

    var body: some Scene {
        WindowGroup {
            Group {
                if authViewModel.isAuthenticated {
                    MainTabView()
                        .environmentObject(authViewModel)
                        .environmentObject(themeManager)
                } else {
                    AuthView()
                        .environmentObject(authViewModel)
                        .environmentObject(themeManager)
                }
            }
            .preferredColorScheme(themeManager.colorScheme)
            .onAppear {
                NotificationService.shared.requestPermission()
            }
        }
    }
}
