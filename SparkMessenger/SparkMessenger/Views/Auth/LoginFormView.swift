import SwiftUI

struct LoginFormView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var phone = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var isLoading = false
    @FocusState private var focused: Field?

    enum Field { case phone, password }

    var body: some View {
        VStack(spacing: 20) {
            GlassCard {
                VStack(spacing: 16) {
                    AuthTextField(
                        placeholder: "Номер телефона",
                        text: $phone,
                        icon: "phone.fill",
                        keyboardType: .phonePad
                    )
                    .focused($focused, equals: .phone)

                    AuthTextField(
                        placeholder: "Пароль",
                        text: $password,
                        icon: "lock.fill",
                        isSecure: !showPassword,
                        trailingButton: AnyView(
                            Button(action: { showPassword.toggle() }) {
                                Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                    .foregroundColor(.white.opacity(0.6))
                            }
                        )
                    )
                    .focused($focused, equals: .password)
                }
                .padding(20)
            }
            .padding(.horizontal, 24)

            Button(action: login) {
                ZStack {
                    if isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text("Войти")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    LinearGradient(
                        colors: [Color(hex: "6C63FF"), Color(hex: "3B82F6")],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
                .shadow(color: Color(hex: "6C63FF").opacity(0.4), radius: 12, y: 4)
            }
            .disabled(phone.isEmpty || password.isEmpty || isLoading)
            .padding(.horizontal, 24)

            Button("Забыли пароль?") { }
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.6))

            if let error = authViewModel.errorMessage {
                Text(error)
                    .font(.system(size: 13))
                    .foregroundColor(Color(hex: "FF6B6B"))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
        }
    }

    private func login() {
        focused = nil
        isLoading = true
        Task {
            await authViewModel.login(phone: phone, password: password)
            isLoading = false
        }
    }
}

struct RegisterFormView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var displayName = ""
    @State private var phone = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showPassword = false
    @State private var isLoading = false
    @State private var agreedToTerms = false

    var passwordsMatch: Bool { password == confirmPassword }
    var canRegister: Bool {
        !displayName.isEmpty && !phone.isEmpty &&
        password.count >= 6 && passwordsMatch && agreedToTerms
    }

    var body: some View {
        VStack(spacing: 20) {
            GlassCard {
                VStack(spacing: 16) {
                    AuthTextField(
                        placeholder: "Имя",
                        text: $displayName,
                        icon: "person.fill"
                    )
                    AuthTextField(
                        placeholder: "Номер телефона",
                        text: $phone,
                        icon: "phone.fill",
                        keyboardType: .phonePad
                    )
                    AuthTextField(
                        placeholder: "Пароль (мин. 6 символов)",
                        text: $password,
                        icon: "lock.fill",
                        isSecure: !showPassword,
                        trailingButton: AnyView(
                            Button(action: { showPassword.toggle() }) {
                                Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                    .foregroundColor(.white.opacity(0.6))
                            }
                        )
                    )
                    AuthTextField(
                        placeholder: "Повторите пароль",
                        text: $confirmPassword,
                        icon: "lock.shield.fill",
                        isSecure: !showPassword
                    )
                    if !confirmPassword.isEmpty && !passwordsMatch {
                        Text("Пароли не совпадают")
                            .font(.system(size: 12))
                            .foregroundColor(Color(hex: "FF6B6B"))
                    }
                }
                .padding(20)
            }
            .padding(.horizontal, 24)

            HStack(spacing: 12) {
                Button(action: { agreedToTerms.toggle() }) {
                    Image(systemName: agreedToTerms ? "checkmark.square.fill" : "square")
                        .foregroundColor(agreedToTerms ? Color(hex: "6C63FF") : .white.opacity(0.5))
                        .font(.system(size: 20))
                }
                Text("Я принимаю условия использования и политику конфиденциальности")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 24)

            Button(action: register) {
                ZStack {
                    if isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Text("Создать аккаунт")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    LinearGradient(
                        colors: canRegister
                            ? [Color(hex: "6C63FF"), Color(hex: "3B82F6")]
                            : [Color.gray.opacity(0.4), Color.gray.opacity(0.3)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
                .shadow(
                    color: canRegister ? Color(hex: "6C63FF").opacity(0.4) : .clear,
                    radius: 12, y: 4
                )
            }
            .disabled(!canRegister || isLoading)
            .padding(.horizontal, 24)
        }
    }

    private func register() {
        isLoading = true
        Task {
            await authViewModel.register(
                displayName: displayName,
                phone: phone,
                password: password
            )
            isLoading = false
        }
    }
}

struct AuthTextField: View {
    let placeholder: String
    @Binding var text: String
    let icon: String
    var keyboardType: UIKeyboardType = .default
    var isSecure: Bool = false
    var trailingButton: AnyView? = nil

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.white.opacity(0.6))
                .frame(width: 20)

            Group {
                if isSecure {
                    SecureField(placeholder, text: $text)
                } else {
                    TextField(placeholder, text: $text)
                        .keyboardType(keyboardType)
                }
            }
            .font(.system(size: 15))
            .foregroundColor(.white)
            .tint(Color(hex: "6C63FF"))

            if let trailing = trailingButton {
                trailing
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.white.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.15), lineWidth: 1)
        )
    }
}

struct GlassCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    var body: some View {
        content
            .background(.ultraThinMaterial)
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
    }
}
