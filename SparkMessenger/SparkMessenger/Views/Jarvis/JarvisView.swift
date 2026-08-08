import SwiftUI

struct JarvisView: View {
    @StateObject private var viewModel = JarvisViewModel()
    @Environment(\.dismiss) var dismiss
    @State private var inputText = ""
    @State private var showSkills = false
    @FocusState private var inputFocused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                jarvisBackground
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    jarvisHeader
                    conversationArea
                    inputBar
                }
            }
            .preferredColorScheme(.dark)
            .navigationBarHidden(true)
            .sheet(isPresented: $showSkills) {
                SkillsCatalogView(
                    registry: viewModel.registry,
                    memory: viewModel.memory
                )
            }
        }
    }

    private var jarvisBackground: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "0A0A1A"), Color(hex: "0F0C29"), Color(hex: "1A1A2E")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            ForEach(0..<5) { i in
                Circle()
                    .fill(
                        [Color(hex: "6C63FF"), Color(hex: "3B82F6"), Color(hex: "00C9FF")]
                            .randomElement()!
                            .opacity(0.06)
                    )
                    .frame(width: CGFloat.random(in: 100...250))
                    .blur(radius: 40)
                    .offset(
                        x: CGFloat.random(in: -150...150),
                        y: CGFloat.random(in: -300...300)
                    )
            }
        }
    }

    private var jarvisHeader: some View {
        HStack(spacing: 16) {
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.down")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))
            }

            Spacer()

            VStack(spacing: 4) {
                HStack(spacing: 8) {
                    JarvisOrb(size: 32, isActive: viewModel.isListening)
                    Text("Jarvis")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
                Text(viewModel.statusText)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.5))
            }

            Spacer()

            Button(action: { showSkills = true }) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 18))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 16)
    }

    private var conversationArea: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 16) {
                    if viewModel.messages.isEmpty {
                        jarvisWelcome
                    } else {
                        ForEach(viewModel.messages) { msg in
                            JarvisMessageRow(message: msg)
                                .id(msg.id)
                        }
                    }
                    if viewModel.isThinking {
                        JarvisThinkingBubble()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
            }
            .onChange(of: viewModel.messages.count) { _ in
                if let last = viewModel.messages.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
    }

    private var jarvisWelcome: some View {
        VStack(spacing: 24) {
            JarvisOrb(size: 90, isActive: false)
                .padding(.top, 30)

            VStack(spacing: 8) {
                Text("Привет! Я Jarvis")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.white)
                Text("Ваш умный помощник в SparkMessenger")
                    .font(.system(size: 15))
                    .foregroundColor(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 2), spacing: 10) {
                ForEach(JarvisViewModel.quickActions) { action in
                    JarvisQuickAction(action: action) {
                        viewModel.sendMessage(action.prompt)
                    }
                }
            }
        }
    }

    private var inputBar: some View {
        VStack(spacing: 0) {
            Divider().background(Color.white.opacity(0.1))

            HStack(spacing: 12) {
                Button(action: { viewModel.toggleVoice() }) {
                    ZStack {
                        Circle()
                            .fill(viewModel.isListening
                                  ? Color(hex: "FF6B6B").opacity(0.2)
                                  : Color.white.opacity(0.1))
                            .frame(width: 44, height: 44)

                        Image(systemName: viewModel.isListening ? "stop.fill" : "mic.fill")
                            .font(.system(size: 18))
                            .foregroundColor(viewModel.isListening ? Color(hex: "FF6B6B") : .white.opacity(0.7))
                    }
                }

                HStack(spacing: 10) {
                    TextField("Спросите Jarvis...", text: $inputText)
                        .font(.system(size: 15))
                        .foregroundColor(.white)
                        .tint(Color(hex: "6C63FF"))
                        .focused($inputFocused)

                    if !inputText.isEmpty {
                        Button(action: { inputText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.white.opacity(0.4))
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.08))
                .cornerRadius(22)
                .overlay(
                    RoundedRectangle(cornerRadius: 22)
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                )

                Button(action: sendMessage) {
                    ZStack {
                        Circle()
                            .fill(inputText.isEmpty
                                  ? Color.white.opacity(0.1)
                                  : LinearGradient(
                                    colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                                    startPoint: .topLeading, endPoint: .bottomTrailing
                                  ))
                            .frame(width: 44, height: 44)

                        Image(systemName: "arrow.up")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(inputText.isEmpty ? .white.opacity(0.3) : .white)
                    }
                }
                .disabled(inputText.isEmpty)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(Color(hex: "0A0A1A"))
    }

    private func sendMessage() {
        guard !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        viewModel.sendMessage(inputText)
        inputText = ""
        inputFocused = false
    }
}

struct JarvisOrb: View {
    let size: CGFloat
    let isActive: Bool
    @State private var pulse = false
    @State private var rotate = false

    var body: some View {
        ZStack {
            if isActive {
                ForEach(0..<3) { i in
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [Color(hex: "6C63FF").opacity(0.3), Color(hex: "00C9FF").opacity(0.1)],
                                startPoint: .top, endPoint: .bottom
                            ),
                            lineWidth: 1
                        )
                        .frame(width: size + CGFloat(i) * (size * 0.3), height: size + CGFloat(i) * (size * 0.3))
                        .scaleEffect(pulse ? 1.05 : 0.95)
                        .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true).delay(Double(i) * 0.3), value: pulse)
                }
            }

            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6"), Color(hex: "00C9FF")],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
                .frame(width: size, height: size)
                .shadow(color: Color(hex: "6C63FF").opacity(isActive ? 0.7 : 0.3), radius: isActive ? 20 : 10)

            Image(systemName: "waveform")
                .font(.system(size: size * 0.4, weight: .bold))
                .foregroundColor(.white)
                .scaleEffect(isActive ? 1.1 : 1.0)
                .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: isActive)
        }
        .onAppear { pulse = true }
    }
}

struct JarvisMessageRow: View {
    let message: JarvisMessage
    @State private var appear = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if !message.isFromUser {
                JarvisOrb(size: 32, isActive: false)
            }

            VStack(alignment: message.isFromUser ? .trailing : .leading, spacing: 6) {
                Text(message.content)
                    .font(.system(size: 15))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(
                        message.isFromUser
                        ? Color(hex: "6C63FF").opacity(0.3)
                        : Color.white.opacity(0.08)
                    )
                    .cornerRadius(18, corners: message.isFromUser
                                  ? [.topLeft, .topRight, .bottomLeft]
                                  : [.topLeft, .topRight, .bottomRight])
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )

                if !message.suggestions.isEmpty {
                    suggestionChips(message.suggestions)
                }

                Text(message.timestamp.messageTimeString)
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.3))
            }
            .frame(maxWidth: UIScreen.main.bounds.width * 0.75, alignment: message.isFromUser ? .trailing : .leading)

            if message.isFromUser {
                Circle()
                    .fill(Color(hex: "6C63FF").opacity(0.3))
                    .frame(width: 32, height: 32)
                    .overlay(
                        Image(systemName: "person.fill")
                            .font(.system(size: 14))
                            .foregroundColor(.white)
                    )
            }
        }
        .frame(maxWidth: .infinity, alignment: message.isFromUser ? .trailing : .leading)
        .scaleEffect(appear ? 1 : 0.85)
        .opacity(appear ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { appear = true }
        }
    }

    private func suggestionChips(_ suggestions: [String]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(suggestions, id: \.self) { s in
                    Text(s)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color(hex: "6C63FF"))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color(hex: "6C63FF").opacity(0.12))
                        .cornerRadius(14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color(hex: "6C63FF").opacity(0.3), lineWidth: 1)
                        )
                }
            }
        }
    }
}

struct JarvisThinkingBubble: View {
    @State private var dot1 = false
    @State private var dot2 = false
    @State private var dot3 = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            JarvisOrb(size: 32, isActive: true)

            HStack(spacing: 6) {
                ForEach([(dot1, 0.0), (dot2, 0.15), (dot3, 0.3)], id: \.1) { active, delay in
                    Circle()
                        .fill(Color.white.opacity(0.7))
                        .frame(width: 7, height: 7)
                        .scaleEffect(active ? 1.3 : 0.7)
                        .animation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true).delay(delay), value: active)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(Color.white.opacity(0.08))
            .cornerRadius(18, corners: [.topLeft, .topRight, .bottomRight])
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear {
            dot1 = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { dot2 = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) { dot3 = true }
        }
    }
}

struct JarvisQuickAction: View {
    let action: JarvisViewModel.QuickAction
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                Image(systemName: action.icon)
                    .font(.system(size: 16))
                    .foregroundColor(Color(hex: "6C63FF"))
                    .frame(width: 30)
                Text(action.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.85))
                    .multilineTextAlignment(.leading)
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.white.opacity(0.07))
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
        }
    }
}
