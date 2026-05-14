import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: Tab = .chats
    @State private var showJarvis = false
    @EnvironmentObject var themeManager: ThemeManager

    enum Tab: Int, CaseIterable {
        case chats, contacts, store, profile
        var title: String {
            switch self {
            case .chats: return "Чаты"
            case .contacts: return "Контакты"
            case .store: return "Магазин"
            case .profile: return "Профиль"
            }
        }
        var icon: String {
            switch self {
            case .chats: return "message.fill"
            case .contacts: return "person.2.fill"
            case .store: return "bag.fill"
            case .profile: return "person.circle.fill"
            }
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TabView(selection: $selectedTab) {
                ChatListView()
                    .tag(Tab.chats)
                    .tabItem { Label(Tab.chats.title, systemImage: Tab.chats.icon) }
                ContactsView()
                    .tag(Tab.contacts)
                    .tabItem { Label(Tab.contacts.title, systemImage: Tab.contacts.icon) }
                StoreView()
                    .tag(Tab.store)
                    .tabItem { Label(Tab.store.title, systemImage: Tab.store.icon) }
                ProfileView()
                    .tag(Tab.profile)
                    .tabItem { Label(Tab.profile.title, systemImage: Tab.profile.icon) }
            }
            .accentColor(themeManager.accentColor)

            JarvisFAB(isPresented: $showJarvis)
                .padding(.trailing, 20)
                .padding(.bottom, 90)
        }
        .sheet(isPresented: $showJarvis) {
            JarvisView()
                .environmentObject(themeManager)
        }
    }
}

struct JarvisFAB: View {
    @Binding var isPresented: Bool
    @State private var isPulsing = false

    var body: some View {
        Button(action: { isPresented = true }) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56)
                    .shadow(color: Color(hex: "6C63FF").opacity(0.4), radius: isPulsing ? 16 : 8)
                    .scaleEffect(isPulsing ? 1.05 : 1.0)

                Image(systemName: "waveform.circle.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundColor(.white)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                isPulsing = true
            }
        }
        .accessibilityLabel("Открыть Jarvis")
    }
}
