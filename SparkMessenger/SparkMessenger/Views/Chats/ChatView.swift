import SwiftUI
import PhotosUI

struct ChatView: View {
    let chat: Chat
    @StateObject private var viewModel: ChatViewModel
    @State private var messageText = ""
    @State private var showAttachMenu = false
    @State private var showStickerPicker = false
    @State private var showCall = false
    @State private var showVideoCall = false
    @State private var showThemePicker = false
    @State private var replyTo: Message?
    @State private var selectedItems: [PhotosPickerItem] = []
    @FocusState private var inputFocused: Bool
    @Environment(\.dismiss) var dismiss

    init(chat: Chat) {
        self.chat = chat
        _viewModel = StateObject(wrappedValue: ChatViewModel(chat: chat))
    }

    var body: some View {
        ZStack {
            chatBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                messagesList
                    .animation(.default, value: viewModel.messages.count)

                inputArea
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarContent }
        .sheet(isPresented: $showCall) {
            VoiceCallView(contact: chat.displayName, avatarColors: [])
        }
        .sheet(isPresented: $showVideoCall) {
            VideoCallView(contact: chat.displayName)
        }
        .sheet(isPresented: $showStickerPicker) {
            StickerPickerSheet { sticker in
                viewModel.sendSticker(sticker)
                showStickerPicker = false
            }
        }
        .sheet(isPresented: $showThemePicker) {
            ChatThemePickerView(currentTheme: chat.theme) { theme in
                viewModel.applyTheme(theme)
            }
        }
        .onAppear { viewModel.markAsRead() }
        .onTapGesture { inputFocused = false }
    }

    private var chatBackground: some View {
        Group {
            switch chat.theme.backgroundType {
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

    private var messagesList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(viewModel.messages) { message in
                        MessageBubbleView(
                            message: message,
                            isFromMe: message.senderId == viewModel.currentUserId,
                            theme: chat.theme,
                            onReply: { replyTo = message },
                            onReact: { emoji in viewModel.addReaction(emoji, to: message) }
                        )
                        .id(message.id)
                    }
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 8)
            }
            .onChange(of: viewModel.messages.count) { _ in
                if let last = viewModel.messages.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
    }

    private var inputArea: some View {
        VStack(spacing: 0) {
            if let reply = replyTo {
                ReplyPreviewBar(message: reply, onCancel: { replyTo = nil })
            }

            HStack(alignment: .bottom, spacing: 10) {
                Button(action: { showAttachMenu.toggle() }) {
                    Image(systemName: showAttachMenu ? "xmark.circle.fill" : "plus.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(Color(hex: "6C63FF"))
                        .rotationEffect(.degrees(showAttachMenu ? 45 : 0))
                        .animation(.spring(response: 0.3), value: showAttachMenu)
                }

                HStack(spacing: 8) {
                    TextField("Сообщение...", text: $messageText, axis: .vertical)
                        .font(.system(size: 15))
                        .lineLimit(1...6)
                        .focused($inputFocused)
                        .padding(.vertical, 10)

                    Button(action: { showStickerPicker = true }) {
                        Image(systemName: "face.smiling")
                            .font(.system(size: 22))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal, 14)
                .background(Color(.systemBackground))
                .cornerRadius(24)
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(Color(.systemGray4), lineWidth: 1)
                )

                Button(action: sendMessage) {
                    Image(systemName: messageText.isEmpty ? "mic.fill" : "arrow.up.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(Color(hex: "6C63FF"))
                        .scaleEffect(messageText.isEmpty ? 1.0 : 1.1)
                        .animation(.spring(response: 0.2), value: messageText.isEmpty)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.regularMaterial)

            if showAttachMenu {
                AttachmentMenuView(
                    onPhotoVideo: { showAttachMenu = false },
                    onDocument: { showAttachMenu = false },
                    onLocation: { showAttachMenu = false },
                    onContact: { showAttachMenu = false }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.spring(response: 0.35), value: showAttachMenu)
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            ChatHeaderView(chat: chat)
        }
        ToolbarItem(placement: .navigationBarTrailing) {
            HStack(spacing: 4) {
                Button(action: { showCall = true }) {
                    Image(systemName: "phone.fill")
                        .font(.system(size: 17))
                }
                Button(action: { showVideoCall = true }) {
                    Image(systemName: "video.fill")
                        .font(.system(size: 17))
                }
                Menu {
                    Button(action: { showThemePicker = true }) {
                        Label("Тема оформления", systemImage: "paintbrush")
                    }
                    Button(action: {}) {
                        Label("Очистить историю", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 17))
                }
            }
            .foregroundColor(Color(hex: "6C63FF"))
        }
    }

    private func sendMessage() {
        guard !messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        viewModel.sendMessage(messageText, replyTo: replyTo)
        messageText = ""
        replyTo = nil
    }
}

struct ChatHeaderView: View {
    let chat: Chat

    var body: some View {
        HStack(spacing: 10) {
            ChatAvatarView(chat: chat, size: 36)
            VStack(alignment: .leading, spacing: 1) {
                Text(chat.displayName)
                    .font(.system(size: 16, weight: .semibold))
                if case .direct(let user) = chat.type {
                    Text(user.isOnline ? "в сети" : "был(а) недавно")
                        .font(.system(size: 12))
                        .foregroundColor(user.isOnline ? Color(hex: "2ECC71") : .secondary)
                } else if case .group = chat.type {
                    Text("\(chat.members.count) участников")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

struct ReplyPreviewBar: View {
    let message: Message
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Rectangle()
                .fill(Color(hex: "6C63FF"))
                .frame(width: 3)
                .cornerRadius(2)

            VStack(alignment: .leading, spacing: 2) {
                Text("Ответ")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color(hex: "6C63FF"))
                Text(message.content.preview)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button(action: onCancel) {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(.systemBackground).opacity(0.9))
    }
}

struct AttachmentMenuView: View {
    let onPhotoVideo: () -> Void
    let onDocument: () -> Void
    let onLocation: () -> Void
    let onContact: () -> Void

    private let items: [(String, String, Color, () -> Void)]
    init(
        onPhotoVideo: @escaping () -> Void,
        onDocument: @escaping () -> Void,
        onLocation: @escaping () -> Void,
        onContact: @escaping () -> Void
    ) {
        self.onPhotoVideo = onPhotoVideo
        self.onDocument = onDocument
        self.onLocation = onLocation
        self.onContact = onContact
        self.items = [
            ("photo.fill", "Фото/Видео", Color(hex: "6C63FF"), onPhotoVideo),
            ("doc.fill", "Документ", Color(hex: "3B82F6"), onDocument),
            ("location.fill", "Локация", Color(hex: "2ECC71"), onLocation),
            ("person.fill", "Контакт", Color(hex: "FF6B6B"), onContact)
        ]
    }

    var body: some View {
        HStack(spacing: 20) {
            ForEach(items, id: \.0) { icon, title, color, action in
                Button(action: action) {
                    VStack(spacing: 8) {
                        Circle()
                            .fill(color.opacity(0.15))
                            .frame(width: 52, height: 52)
                            .overlay(
                                Image(systemName: icon)
                                    .font(.system(size: 22))
                                    .foregroundColor(color)
                            )
                        Text(title)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(.regularMaterial)
    }
}

struct StickerPickerSheet: View {
    let onSelect: (Sticker) -> Void
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                    ForEach(Sticker.mockStickers) { sticker in
                        Button(action: { onSelect(sticker); dismiss() }) {
                            Text(sticker.emoji)
                                .font(.system(size: 36))
                                .frame(width: 56, height: 56)
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Стикеры")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
