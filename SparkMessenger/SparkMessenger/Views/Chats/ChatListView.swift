import SwiftUI

struct ChatListView: View {
    @StateObject private var viewModel = ChatListViewModel()
    @State private var searchText = ""
    @State private var showNewChat = false
    @State private var showNewGroup = false
    @EnvironmentObject var themeManager: ThemeManager

    var filteredChats: [Chat] {
        if searchText.isEmpty { return viewModel.chats }
        return viewModel.chats.filter {
            $0.displayName.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()

                VStack(spacing: 0) {
                    SearchBar(text: $searchText, placeholder: "Поиск по чатам")
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)

                    if filteredChats.isEmpty {
                        EmptyChatListView(searchText: searchText)
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(filteredChats) { chat in
                                    NavigationLink(destination: ChatView(chat: chat)) {
                                        ChatRowView(chat: chat)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                    Divider().padding(.leading, 80)
                                }
                            }
                            .background(Color(.systemBackground))
                            .cornerRadius(16)
                            .padding(.horizontal, 16)
                        }
                    }
                }
            }
            .navigationTitle("Сообщения")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: { showNewChat = true }) {
                            Label("Новый чат", systemImage: "square.and.pencil")
                        }
                        Button(action: { showNewGroup = true }) {
                            Label("Создать группу", systemImage: "person.3.fill")
                        }
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(themeManager.accentColor)
                    }
                }
            }
            .sheet(isPresented: $showNewChat) {
                NewChatView()
            }
            .sheet(isPresented: $showNewGroup) {
                NewGroupView()
            }
        }
        .onAppear { viewModel.loadChats() }
    }
}

struct ChatRowView: View {
    let chat: Chat
    @State private var appear = false

    var body: some View {
        HStack(spacing: 14) {
            ChatAvatarView(chat: chat, size: 54)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(chat.displayName)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    Spacer()

                    if let last = chat.lastMessage {
                        Text(last.timestamp.chatTimeString)
                            .font(.system(size: 12))
                            .foregroundColor(chat.unreadCount > 0 ? Color(hex: "6C63FF") : .secondary)
                    }
                }

                HStack {
                    if let last = chat.lastMessage {
                        if case .direct = chat.type {
                            Image(systemName: last.status.icon)
                                .font(.system(size: 11))
                                .foregroundColor(last.status == .read ? Color(hex: "6C63FF") : .secondary)
                        }
                        Text(last.content.preview)
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    if chat.unreadCount > 0 {
                        Text("\(chat.unreadCount)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(
                                chat.isMuted
                                ? Color.secondary
                                : Color(hex: "6C63FF")
                            )
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

struct ChatAvatarView: View {
    let chat: Chat
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(
                    colors: avatarColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .frame(width: size, height: size)

            Text(initials)
                .font(.system(size: size * 0.38, weight: .bold))
                .foregroundColor(.white)

            if case .direct(let user) = chat.type, user.isOnline {
                Circle()
                    .fill(Color(hex: "2ECC71"))
                    .frame(width: size * 0.28, height: size * 0.28)
                    .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 2))
                    .offset(x: size * 0.32, y: size * 0.32)
            }
        }
    }

    private var initials: String {
        let name = chat.displayName
        let parts = name.split(separator: " ")
        if parts.count >= 2 {
            return String(parts[0].prefix(1)) + String(parts[1].prefix(1))
        }
        return String(name.prefix(2)).uppercased()
    }

    private var avatarColors: [Color] {
        let hash = chat.displayName.hashValue
        let palettes: [[Color]] = [
            [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
            [Color(hex: "FF6B6B"), Color(hex: "FF8E53")],
            [Color(hex: "2ECC71"), Color(hex: "1ABC9C")],
            [Color(hex: "E91E8C"), Color(hex: "FF4081")],
            [Color(hex: "FF9800"), Color(hex: "FFC107")],
            [Color(hex: "00BCD4"), Color(hex: "2196F3")]
        ]
        return palettes[abs(hash) % palettes.count]
    }
}

struct SearchBar: View {
    @Binding var text: String
    let placeholder: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            TextField(placeholder, text: $text)
                .font(.system(size: 15))
            if !text.isEmpty {
                Button(action: { text = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct EmptyChatListView: View {
    let searchText: String

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: searchText.isEmpty ? "message.circle" : "magnifyingglass")
                .font(.system(size: 60))
                .foregroundColor(.secondary.opacity(0.5))
            Text(searchText.isEmpty ? "Нет сообщений" : "Ничего не найдено")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.secondary)
            Text(searchText.isEmpty ? "Начните новый чат, нажав на карандаш сверху" : "Попробуйте другой запрос")
                .font(.system(size: 14))
                .foregroundColor(.secondary.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
        }
    }
}

struct NewChatView: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            VStack {
                Text("Выберите контакт")
                    .font(.headline)
                    .padding()
                ContactsView(isPickerMode: true)
            }
            .navigationTitle("Новый чат")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
            }
        }
    }
}

struct NewGroupView: View {
    @Environment(\.dismiss) var dismiss
    @State private var groupName = ""
    @State private var step = 1

    var body: some View {
        NavigationStack {
            Form {
                Section("Название группы") {
                    TextField("Введите название...", text: $groupName)
                }
                Section("Участники") {
                    Text("Добавьте участников из контактов")
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Новая группа")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Создать") { dismiss() }
                        .disabled(groupName.isEmpty)
                }
            }
        }
    }
}
