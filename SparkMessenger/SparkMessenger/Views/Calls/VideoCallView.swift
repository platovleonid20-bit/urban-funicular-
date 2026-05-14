import SwiftUI

struct VideoCallView: View {
    let contact: String
    @StateObject private var viewModel = CallViewModel()
    @Environment(\.dismiss) var dismiss
    @State private var showControls = true
    @State private var isMinimized = false
    @State private var pipOffset = CGSize.zero

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            remoteVideoPlaceholder
                .ignoresSafeArea()

            VStack {
                if showControls {
                    topBar
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                Spacer()

                localVideoThumbnail

                if showControls {
                    videoControls
                        .padding(.bottom, 50)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .preferredColorScheme(.dark)
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.25)) {
                showControls.toggle()
            }
        }
        .onAppear { viewModel.startCall() }
    }

    private var remoteVideoPlaceholder: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "0F0C29"), Color(hex: "302B63")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )

            VStack(spacing: 16) {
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
                Text(contact)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)
                Text("Видео отключено")
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
    }

    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(contact)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                Text(viewModel.callStatusText)
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.7))
            }

            Spacer()

            HStack(spacing: 16) {
                Button(action: {}) {
                    Image(systemName: "person.badge.plus")
                        .font(.system(size: 20))
                        .foregroundColor(.white)
                }
                Button(action: {}) {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 20))
                        .foregroundColor(.white)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 60)
        .padding(.bottom, 16)
        .background(
            LinearGradient(
                colors: [.black.opacity(0.7), .clear],
                startPoint: .top, endPoint: .bottom
            )
        )
    }

    private var localVideoThumbnail: some View {
        HStack {
            Spacer()
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(hex: "1C1C1E"))
                    .frame(width: 110, height: 160)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    )

                VStack(spacing: 8) {
                    Image(systemName: "video.slash.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.secondary)
                    Text("Камера выкл.")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
            }
            .shadow(color: .black.opacity(0.4), radius: 12)
            .offset(pipOffset)
            .gesture(
                DragGesture()
                    .onChanged { value in pipOffset = value.translation }
                    .onEnded { _ in
                        withAnimation(.spring()) { pipOffset = .zero }
                    }
            )
            .padding(.trailing, 16)
        }
    }

    private var videoControls: some View {
        VStack(spacing: 24) {
            HStack(spacing: 32) {
                VideoCallControlButton(
                    icon: viewModel.isMuted ? "mic.slash.fill" : "mic.fill",
                    isActive: viewModel.isMuted,
                    activeColor: Color(hex: "FF6B6B")
                ) { viewModel.toggleMute() }

                VideoCallControlButton(
                    icon: "video.slash.fill",
                    isActive: false,
                    activeColor: Color(hex: "FF6B6B")
                ) {}

                VideoCallControlButton(
                    icon: "arrow.triangle.2.circlepath.camera.fill",
                    isActive: false,
                    activeColor: Color(hex: "6C63FF")
                ) {}

                VideoCallControlButton(
                    icon: "sparkles",
                    isActive: false,
                    activeColor: Color(hex: "6C63FF")
                ) {}
            }

            Button(action: { dismiss() }) {
                HStack(spacing: 10) {
                    Image(systemName: "phone.down.fill")
                        .rotationEffect(.degrees(-135))
                    Text("Завершить")
                        .fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 32)
                .padding(.vertical, 16)
                .background(Color(hex: "FF3B30"))
                .cornerRadius(30)
                .shadow(color: Color(hex: "FF3B30").opacity(0.4), radius: 12)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
        .background(
            LinearGradient(
                colors: [.clear, .black.opacity(0.7)],
                startPoint: .top, endPoint: .bottom
            )
        )
    }
}

struct VideoCallControlButton: View {
    let icon: String
    let isActive: Bool
    let activeColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(isActive ? activeColor : Color.white.opacity(0.2))
                .frame(width: 60, height: 60)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 22))
                        .foregroundColor(.white)
                )
        }
    }
}
