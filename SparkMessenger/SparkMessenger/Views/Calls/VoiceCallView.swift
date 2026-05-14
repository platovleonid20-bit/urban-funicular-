import SwiftUI

struct VoiceCallView: View {
    let contact: String
    let avatarColors: [Color]
    @StateObject private var viewModel = CallViewModel()
    @Environment(\.dismiss) var dismiss
    @State private var appear = false

    var body: some View {
        ZStack {
            callBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()
                callerInfo
                Spacer()
                callStatus
                Spacer()
                controlButtons
                    .padding(.bottom, 60)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) { appear = true }
            viewModel.startCall()
        }
        .onDisappear { viewModel.endCall() }
        .preferredColorScheme(.dark)
    }

    private var callBackground: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "0F0C29"), Color(hex: "302B63"), Color(hex: "24243E")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )

            ForEach(0..<3) { i in
                PulsingCircle(delay: Double(i) * 0.4, baseSize: 220 + CGFloat(i) * 60)
                    .opacity(0.1 + Double(i) * 0.05)
            }
        }
    }

    private var callerInfo: some View {
        VStack(spacing: 20) {
            ZStack {
                ForEach(0..<3) { i in
                    Circle()
                        .stroke(Color.white.opacity(0.1 - Double(i) * 0.03), lineWidth: 1)
                        .frame(width: 110 + CGFloat(i) * 28, height: 110 + CGFloat(i) * 28)
                        .scaleEffect(appear ? 1.0 : 0.5)
                        .animation(.spring(response: 0.6).delay(Double(i) * 0.1), value: appear)
                }

                Circle()
                    .fill(LinearGradient(
                        colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    .frame(width: 100, height: 100)
                    .overlay(
                        Text(String(contact.prefix(2)).uppercased())
                            .font(.system(size: 36, weight: .bold))
                            .foregroundColor(.white)
                    )
                    .shadow(color: Color(hex: "6C63FF").opacity(0.5), radius: 20)
                    .scaleEffect(appear ? 1.0 : 0.3)
                    .animation(.spring(response: 0.6, dampingFraction: 0.7), value: appear)
            }

            VStack(spacing: 6) {
                Text(contact)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.white)
                Text("+7 999 123-45-67")
                    .font(.system(size: 15))
                    .foregroundColor(.white.opacity(0.6))
            }
            .opacity(appear ? 1 : 0)
            .offset(y: appear ? 0 : 20)
            .animation(.spring(response: 0.5).delay(0.2), value: appear)
        }
    }

    private var callStatus: some View {
        HStack(spacing: 8) {
            if viewModel.callState == .connecting {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(0.8)
            } else if viewModel.callState == .active {
                Circle()
                    .fill(Color(hex: "2ECC71"))
                    .frame(width: 8, height: 8)
            }
            Text(viewModel.callStatusText)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.white.opacity(0.8))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(.white.opacity(0.1))
        .cornerRadius(20)
    }

    private var controlButtons: some View {
        VStack(spacing: 32) {
            HStack(spacing: 40) {
                CallControlButton(icon: viewModel.isMuted ? "mic.slash.fill" : "mic.fill",
                                  label: viewModel.isMuted ? "Вкл. микр." : "Выкл. микр.",
                                  color: viewModel.isMuted ? Color(hex: "FF6B6B") : .white.opacity(0.2)) {
                    viewModel.toggleMute()
                }
                CallControlButton(icon: viewModel.isSpeakerOn ? "speaker.wave.3.fill" : "speaker.fill",
                                  label: "Динамик",
                                  color: viewModel.isSpeakerOn ? Color(hex: "6C63FF") : .white.opacity(0.2)) {
                    viewModel.toggleSpeaker()
                }
                CallControlButton(icon: "video.fill", label: "Видео", color: .white.opacity(0.2)) {}
                CallControlButton(icon: "person.2.fill", label: "Добавить", color: .white.opacity(0.2)) {}
            }

            Button(action: { dismiss() }) {
                ZStack {
                    Circle()
                        .fill(Color(hex: "FF3B30"))
                        .frame(width: 72, height: 72)
                        .shadow(color: Color(hex: "FF3B30").opacity(0.5), radius: 16)

                    Image(systemName: "phone.down.fill")
                        .font(.system(size: 28))
                        .foregroundColor(.white)
                        .rotationEffect(.degrees(-135))
                }
            }
        }
    }
}

struct CallControlButton: View {
    let icon: String
    let label: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Circle()
                    .fill(color)
                    .frame(width: 56, height: 56)
                    .overlay(
                        Image(systemName: icon)
                            .font(.system(size: 22))
                            .foregroundColor(.white)
                    )
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
    }
}

struct PulsingCircle: View {
    let delay: Double
    let baseSize: CGFloat
    @State private var scale: CGFloat = 1.0

    var body: some View {
        Circle()
            .fill(Color(hex: "6C63FF"))
            .frame(width: baseSize, height: baseSize)
            .scaleEffect(scale)
            .onAppear {
                withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true).delay(delay)) {
                    scale = 1.15
                }
            }
    }
}
