import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = ProfileViewModel()
    @State private var showEditProfile = false
    @State private var showPrivacy = false
    @State private var showNotifications = false
    @State private var showThemes = false
    @State private var showTransactions = false
    @State private var showLogoutAlert = false

    var user: User { authViewModel.currentUser ?? User.preview }

    var body: some View {
        NavigationStack {
            List {
                profileHeaderSection
                sparkSection
                settingsSections
                dangerSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Профиль")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showEditProfile = true }) {
                        Text("Изменить")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(Color(hex: "6C63FF"))
                    }
                }
            }
        }
        .sheet(isPresented: $showEditProfile) { EditProfileView(user: user) }
        .sheet(isPresented: $showPrivacy) { PrivacySettingsView() }
        .sheet(isPresented: $showNotifications) { NotificationSettingsView() }
        .sheet(isPresented: $showTransactions) { TransactionHistoryView() }
        .alert("Выйти из аккаунта?", isPresented: $showLogoutAlert) {
            Button("Выйти", role: .destructive) { authViewModel.logout() }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Вы уверены, что хотите выйти из аккаунта?")
        }
    }

    private var profileHeaderSection: some View {
        Section {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(
                            colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ))
                        .frame(width: 70, height: 70)
                    Text(String(user.displayName.prefix(2)).uppercased())
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)

                    if user.isPremium {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 13))
                            .foregroundColor(Color(hex: "FFD700"))
                            .offset(x: 25, y: -25)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(user.displayName)
                            .font(.system(size: 20, weight: .bold))
                        if user.isPremium {
                            Text("Premium")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(
                                    LinearGradient(
                                        colors: [Color(hex: "FFD700"), Color(hex: "FFA500")],
                                        startPoint: .leading, endPoint: .trailing
                                    )
                                )
                                .cornerRadius(8)
                        }
                    }
                    Text("@\(user.username)")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                    Text(user.bio.isEmpty ? "Статус не указан" : user.bio)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
            }
            .padding(.vertical, 8)
        }
    }

    private var sparkSection: some View {
        Section("Spark Кошелёк") {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(
                            colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ))
                        .frame(width: 44, height: 44)
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Баланс Spark")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    Text("\(user.sparkBalance) Spark")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(Color(hex: "6C63FF"))
                }
                Spacer()
                Button("Пополнить") {}
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(hex: "6C63FF"))
            }

            Button(action: { showTransactions = true }) {
                Label("История операций", systemImage: "clock.arrow.circlepath")
                    .foregroundColor(.primary)
            }
        }
    }

    @ViewBuilder
    private var settingsSections: some View {
        Section("Настройки") {
            Button(action: { showPrivacy = true }) {
                Label("Конфиденциальность", systemImage: "lock.shield.fill")
                    .foregroundColor(.primary)
            }
            Button(action: { showNotifications = true }) {
                Label("Уведомления", systemImage: "bell.fill")
                    .foregroundColor(.primary)
            }
            NavigationLink(destination: AppearanceSettingsView()) {
                Label("Внешний вид", systemImage: "paintbrush.fill")
            }
            NavigationLink(destination: StorageSettingsView()) {
                Label("Данные и хранилище", systemImage: "externaldrive.fill")
            }
        }

        Section("Помощь") {
            Link(destination: URL(string: "https://sparkmessenger.app/support")!) {
                Label("Центр помощи", systemImage: "questionmark.circle.fill")
                    .foregroundColor(.primary)
            }
            Button(action: {}) {
                Label("Сообщить о проблеме", systemImage: "exclamationmark.bubble.fill")
                    .foregroundColor(.primary)
            }
            Button(action: {}) {
                Label("О приложении", systemImage: "info.circle.fill")
                    .foregroundColor(.primary)
            }
        }
    }

    private var dangerSection: some View {
        Section {
            Button(action: { showLogoutAlert = true }) {
                HStack {
                    Spacer()
                    Text("Выйти из аккаунта")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(Color(hex: "FF3B30"))
                    Spacer()
                }
            }
        }
    }
}

struct EditProfileView: View {
    let user: User
    @Environment(\.dismiss) var dismiss
    @State private var displayName: String
    @State private var username: String
    @State private var bio: String

    init(user: User) {
        self.user = user
        _displayName = State(initialValue: user.displayName)
        _username = State(initialValue: user.username)
        _bio = State(initialValue: user.bio)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Аватар") {
                    HStack {
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(LinearGradient(
                                    colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                                    startPoint: .topLeading, endPoint: .bottomTrailing
                                ))
                                .frame(width: 80, height: 80)
                            Text(String(displayName.prefix(2)).uppercased())
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .overlay(
                            Button(action: {}) {
                                Circle()
                                    .fill(Color(.systemGray))
                                    .frame(width: 28, height: 28)
                                    .overlay(
                                        Image(systemName: "camera.fill")
                                            .font(.system(size: 12))
                                            .foregroundColor(.white)
                                    )
                            }
                            .offset(x: 28, y: 28)
                        )
                        Spacer()
                    }
                    .padding(.vertical, 8)
                }

                Section("Основное") {
                    TextField("Имя", text: $displayName)
                    TextField("Имя пользователя", text: $username)
                        .autocapitalization(.none)
                }

                Section("О себе") {
                    TextEditor(text: $bio)
                        .frame(minHeight: 80)
                }
            }
            .navigationTitle("Редактировать профиль")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }
}

struct PrivacySettingsView: View {
    @Environment(\.dismiss) var dismiss
    @State private var settings = PrivacySettings.default

    var body: some View {
        NavigationStack {
            Form {
                Section("Видимость") {
                    PrivacyPickerRow(title: "Последняя активность", selection: $settings.showLastSeen)
                    PrivacyPickerRow(title: "Фото профиля", selection: $settings.showProfilePhoto)
                    PrivacyPickerRow(title: "Биография", selection: $settings.showBio)
                    PrivacyPickerRow(title: "Звонки от", selection: $settings.allowCallsFrom)
                }

                Section("Безопасность") {
                    Toggle("Двухфакторная аутентификация", isOn: $settings.twoFactorEnabled)
                    Toggle("Уведомления о прочтении", isOn: $settings.readReceipts)
                }

                Section("Исчезающие сообщения") {
                    Picker("По умолчанию", selection: $settings.disappearingMessages) {
                        ForEach(DisappearingOption.allCases, id: \.self) {
                            Text($0.rawValue)
                        }
                    }
                }

                Section("Шифрование") {
                    HStack {
                        Image(systemName: "lock.fill")
                            .foregroundColor(Color(hex: "2ECC71"))
                        Text("Сквозное шифрование включено")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                    Button("Просмотреть ключ безопасности") {}
                        .foregroundColor(Color(hex: "6C63FF"))
                }
            }
            .navigationTitle("Конфиденциальность")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { dismiss() }
                }
            }
        }
    }
}

struct PrivacyPickerRow: View {
    let title: String
    @Binding var selection: VisibilityOption

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Picker("", selection: $selection) {
                ForEach(VisibilityOption.allCases, id: \.self) {
                    Text($0.rawValue)
                }
            }
            .pickerStyle(.menu)
        }
    }
}

struct NotificationSettingsView: View {
    @Environment(\.dismiss) var dismiss
    @State private var messages = true
    @State private var calls = true
    @State private var groups = true
    @State private var previews = true
    @State private var sounds = true
    @State private var vibration = true

    var body: some View {
        NavigationStack {
            Form {
                Section("Уведомления") {
                    Toggle("Сообщения", isOn: $messages)
                    Toggle("Звонки", isOn: $calls)
                    Toggle("Групповые чаты", isOn: $groups)
                }
                Section("Настройки") {
                    Toggle("Показывать предпросмотр", isOn: $previews)
                    Toggle("Звук", isOn: $sounds)
                    Toggle("Вибрация", isOn: $vibration)
                }
            }
            .navigationTitle("Уведомления")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { dismiss() }
                }
            }
        }
    }
}

struct AppearanceSettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager

    var body: some View {
        Form {
            Section("Тема приложения") {
                Picker("Цветовая схема", selection: $themeManager.selectedScheme) {
                    Text("Системная").tag(ThemeManager.ColorSchemeOption.system)
                    Text("Светлая").tag(ThemeManager.ColorSchemeOption.light)
                    Text("Тёмная").tag(ThemeManager.ColorSchemeOption.dark)
                }
                .pickerStyle(.segmented)
            }

            Section("Акцентный цвет") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                    ForEach(ThemeManager.accentColors, id: \.0) { name, hex in
                        Button(action: { themeManager.setAccentColor(hex) }) {
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 36, height: 36)
                                .overlay(
                                    Circle().stroke(Color.primary.opacity(0.2), lineWidth: 1)
                                )
                                .overlay(
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(.white)
                                        .opacity(themeManager.accentHex == hex ? 1 : 0)
                                )
                        }
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .navigationTitle("Внешний вид")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct StorageSettingsView: View {
    var body: some View {
        Form {
            Section("Хранилище") {
                HStack {
                    Text("Использовано")
                    Spacer()
                    Text("245 МБ").foregroundColor(.secondary)
                }
                HStack {
                    Text("Медиа")
                    Spacer()
                    Text("198 МБ").foregroundColor(.secondary)
                }
                Button("Очистить кэш", role: .destructive) {}
            }
            Section("Загрузка медиа") {
                Toggle("Автоскачивание фото", isOn: .constant(true))
                Toggle("Автоскачивание видео", isOn: .constant(false))
            }
        }
        .navigationTitle("Данные и хранилище")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct TransactionHistoryView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel = StoreViewModel()

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.transactions) { tx in
                    HStack(spacing: 14) {
                        Circle()
                            .fill(tx.amount > 0 ? Color(hex: "2ECC71").opacity(0.12) : Color(hex: "FF6B6B").opacity(0.12))
                            .frame(width: 44, height: 44)
                            .overlay(
                                Image(systemName: tx.type.icon)
                                    .foregroundColor(tx.amount > 0 ? Color(hex: "2ECC71") : Color(hex: "FF6B6B"))
                            )
                        VStack(alignment: .leading, spacing: 3) {
                            Text(tx.description).font(.system(size: 15, weight: .medium))
                            Text(tx.timestamp.chatTimeString).font(.system(size: 12)).foregroundColor(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(tx.amount > 0 ? "+" : "")\(tx.amount)")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(tx.amount > 0 ? Color(hex: "2ECC71") : Color(hex: "FF6B6B"))
                            Text("= \(tx.balance)")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("История операций")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { dismiss() }
                }
            }
        }
    }
}
