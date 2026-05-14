import SwiftUI

struct AuthView: View {
    @State private var showLogin = true
    @EnvironmentObject var authViewModel: AuthViewModel

    var body: some View {
        ZStack {
            AnimatedGradientBackground()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                LogoHeaderView()
                    .padding(.top, 60)
                    .padding(.bottom, 40)

                AuthSegmentControl(showLogin: $showLogin)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 32)

                if showLogin {
                    LoginFormView()
                        .environmentObject(authViewModel)
                        .transition(.asymmetric(
                            insertion: .move(edge: .leading).combined(with: .opacity),
                            removal: .move(edge: .trailing).combined(with: .opacity)
                        ))
                } else {
                    RegisterFormView()
                        .environmentObject(authViewModel)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: showLogin)
        }
    }
}

struct LogoHeaderView: View {
    @State private var scale: CGFloat = 0.8
    @State private var opacity: Double = 0

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 88, height: 88)
                    .shadow(color: Color(hex: "6C63FF").opacity(0.5), radius: 20)

                Image(systemName: "bolt.fill")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundColor(.white)
            }
            .scaleEffect(scale)
            .opacity(opacity)

            VStack(spacing: 4) {
                Text("SparkMessenger")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("Общайся ярко")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
            }
            .opacity(opacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.1)) {
                scale = 1.0
                opacity = 1.0
            }
        }
    }
}

struct AuthSegmentControl: View {
    @Binding var showLogin: Bool

    var body: some View {
        HStack(spacing: 0) {
            ForEach([(true, "Войти"), (false, "Регистрация")], id: \.0) { item in
                Button(action: { showLogin = item.0 }) {
                    Text(item.1)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(showLogin == item.0 ? .white : .white.opacity(0.6))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(showLogin == item.0 ? Color(hex: "6C63FF") : Color.clear)
                        )
                }
            }
        }
        .padding(4)
        .background(Color.white.opacity(0.15))
        .cornerRadius(16)
    }
}

struct AnimatedGradientBackground: View {
    @State private var phase: CGFloat = 0

    var body: some View {
        LinearGradient(
            colors: [
                Color(hex: "0F0C29"),
                Color(hex: "302B63"),
                Color(hex: "24243E")
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(
            ZStack {
                Circle()
                    .fill(Color(hex: "6C63FF").opacity(0.3))
                    .frame(width: 300, height: 300)
                    .blur(radius: 80)
                    .offset(x: -100 + phase * 20, y: -200 + phase * 10)

                Circle()
                    .fill(Color(hex: "3B82F6").opacity(0.2))
                    .frame(width: 250, height: 250)
                    .blur(radius: 60)
                    .offset(x: 100 - phase * 15, y: 200 - phase * 8)
            }
        )
        .onAppear {
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                phase = 1
            }
        }
    }
}
