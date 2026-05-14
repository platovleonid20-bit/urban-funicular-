import SwiftUI

struct MessageBubbleView: View {
    let message: Message
    let isFromMe: Bool
    let theme: ChatTheme
    let onReply: () -> Void
    let onReact: (String) -> Void

    @State private var showReactions = false
    @State private var appear = false

    private let reactionEmojis = ["❤️", "👍", "😂", "😮", "😢", "🔥"]

    var body: some View {
        HStack(alignment: .bottom, spacing: 6) {
            if !isFromMe {
                Circle()
                    .fill(LinearGradient(
                        colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    .frame(width: 28, height: 28)
                    .overlay(Text("A").font(.system(size: 11, weight: .bold)).foregroundColor(.white))
            }

            VStack(alignment: isFromMe ? .trailing : .leading, spacing: 2) {
                bubbleContent
                    .contextMenu {
                        Button(action: onReply) {
                            Label("Ответить", systemImage: "arrowshape.turn.up.left")
                        }
                        Button(action: { UIPasteboard.general.string = message.content.preview }) {
                            Label("Копировать", systemImage: "doc.on.doc")
                        }
                        Button(role: .destructive, action: {}) {
                            Label("Удалить", systemImage: "trash")
                        }
                    }

                if !message.reactions.isEmpty {
                    reactionsRow
                }
            }
            .frame(
                maxWidth: UIScreen.main.bounds.width * 0.75,
                alignment: isFromMe ? .trailing : .leading
            )
        }
        .frame(maxWidth: .infinity, alignment: isFromMe ? .trailing : .leading)
        .padding(.horizontal, 8)
        .scaleEffect(appear ? 1 : 0.8)
        .opacity(appear ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                appear = true
            }
        }
    }

    @ViewBuilder
    private var bubbleContent: some View {
        switch message.content {
        case .text(let text):
            textBubble(text: text)
        case .sticker(_, let stickerId, _):
            stickerView(id: stickerId)
        case .image(let url, let caption):
            imageBubble(url: url, caption: caption)
        case .voiceNote(_, let duration, let waveform):
            voiceNoteBubble(duration: duration, waveform: waveform)
        case .systemEvent(let text):
            systemEventView(text: text)
        default:
            textBubble(text: message.content.preview)
        }
    }

    private func textBubble(text: String) -> some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(text)
                .font(.system(size: 15))
                .foregroundColor(Color(hex: isFromMe ? theme.textColorSent : theme.textColorReceived))
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 4) {
                if message.isEdited {
                    Text("изм.")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.6))
                }
                Text(message.timestamp.messageTimeString)
                    .font(.system(size: 11))
                    .foregroundColor(
                        Color(hex: isFromMe ? theme.textColorSent : theme.textColorReceived).opacity(0.6)
                    )
                if isFromMe {
                    Image(systemName: message.status.icon)
                        .font(.system(size: 11))
                        .foregroundColor(
                            message.status == .read
                            ? Color(hex: "2ECC71")
                            : Color(hex: theme.textColorSent).opacity(0.6)
                        )
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(hex: isFromMe ? theme.bubbleColorSent : theme.bubbleColorReceived))
        .cornerRadius(isFromMe ? 18 : 18, corners: isFromMe ? [.topLeft, .topRight, .bottomLeft] : [.topLeft, .topRight, .bottomRight])
        .shadow(color: .black.opacity(0.06), radius: 3, y: 1)
    }

    private func stickerView(id: String) -> some View {
        let emoji = Sticker.mockStickers.first(where: { $0.id == id })?.emoji ?? "😊"
        return Text(emoji)
            .font(.system(size: 72))
            .padding(4)
    }

    private func imageBubble(url: String, caption: String?) -> some View {
        VStack(alignment: .trailing, spacing: 4) {
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.systemGray5))
                .frame(width: 220, height: 160)
                .overlay(
                    Image(systemName: "photo")
                        .font(.system(size: 32))
                        .foregroundColor(.secondary)
                )

            if let caption = caption, !caption.isEmpty {
                Text(caption)
                    .font(.system(size: 14))
                    .padding(.horizontal, 10)
                    .padding(.bottom, 8)
            }
        }
        .background(Color(hex: isFromMe ? theme.bubbleColorSent : theme.bubbleColorReceived))
        .cornerRadius(16)
    }

    private func voiceNoteBubble(duration: TimeInterval, waveform: [Float]) -> some View {
        HStack(spacing: 12) {
            Button(action: {}) {
                Image(systemName: "play.fill")
                    .font(.system(size: 18))
                    .foregroundColor(Color(hex: isFromMe ? theme.textColorSent : theme.textColorReceived))
            }

            WaveformView(waveform: waveform, color: Color(hex: isFromMe ? theme.textColorSent : theme.textColorReceived))
                .frame(width: 100, height: 28)

            Text(duration.voiceDurationString)
                .font(.system(size: 12))
                .foregroundColor(Color(hex: isFromMe ? theme.textColorSent : theme.textColorReceived).opacity(0.7))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color(hex: isFromMe ? theme.bubbleColorSent : theme.bubbleColorReceived))
        .cornerRadius(22)
    }

    private func systemEventView(text: String) -> some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundColor(.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color(.systemGray6))
            .cornerRadius(10)
    }

    private var reactionsRow: some View {
        HStack(spacing: 4) {
            ForEach(Dictionary(grouping: message.reactions, by: \.emoji).sorted(by: { $0.key < $1.key }), id: \.key) { emoji, reactions in
                HStack(spacing: 3) {
                    Text(emoji).font(.system(size: 14))
                    if reactions.count > 1 {
                        Text("\(reactions.count)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color(.systemBackground))
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.08), radius: 2)
            }
        }
    }
}

struct WaveformView: View {
    let waveform: [Float]
    let color: Color

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 2) {
                let displayWaveform = waveform.isEmpty ? Array(repeating: Float.random(in: 0.1...1.0), count: 20) : waveform
                ForEach(Array(displayWaveform.prefix(25).enumerated()), id: \.offset) { _, val in
                    Capsule()
                        .fill(color)
                        .frame(width: 2, height: geo.size.height * CGFloat(max(0.1, val)))
                }
            }
            .frame(maxHeight: .infinity)
        }
    }
}

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

extension TimeInterval {
    var voiceDurationString: String {
        let m = Int(self) / 60
        let s = Int(self) % 60
        return String(format: "%d:%02d", m, s)
    }
}
