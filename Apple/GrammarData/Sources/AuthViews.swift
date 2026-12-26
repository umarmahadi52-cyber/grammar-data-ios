import SwiftUI

// MARK: - Root View

struct RootView: View {
    @EnvironmentObject private var appState: AppState
    @AppStorage("onboarding_completed") private var onboardingCompleted = false

    var body: some View {
        Group {
            if !onboardingCompleted {
                OnboardingView {
                    onboardingCompleted = true
                }
            } else if appState.token == nil {
                AuthView()
            } else {
                MainView()
            }
        }
    }
}


// MARK: - Onboarding

struct OnboardingView: View {
    let onFinish: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                RoundedRectangle(cornerRadius: 28)
                    .fill(GDColor.forest)
                    .frame(width: 112, height: 112)

                Text("G")
                    .font(.system(size: 68, weight: .heavy))
                    .foregroundStyle(.white)
            }

            Text("GRAMMAR DATA")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(GDColor.darkGreen)

            Text("Buy data, airtime, and manage your wallet.")
                .multilineTextAlignment(.center)
                .foregroundStyle(GDColor.muted)
                .padding(.horizontal)

            Spacer()

            Button("Get Started", action: onFinish)
                .buttonStyle(.borderedProminent)
                .tint(GDColor.forest)
                .controlSize(.large)
                .padding(.horizontal)
        }
        .padding(.bottom, 32)
    }
}


// MARK: - Authentication

struct AuthView: View {
    @State private var mode: AuthMode = .login

    enum AuthMode {
        case login
        case register
    }

    var body: some View {
        NavigationStack {
            Group {
                switch mode {
                case .login:
                    LoginView(
                        onRegister: {
                            mode = .register
                        }
                    )

                case .register:
                    RegisterView(
                        onLogin: {
                            mode = .login
                        }
                    )
                }
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("GRAMMAR DATA")
                        .font(.headline)
                }
            }
        }
    }
}


// MARK: - Login

struct LoginView: View {
    @EnvironmentObject private var appState: AppState

    let onRegister: () -> Void

    @State private var phone = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var message = ""

    var body: some View {
        Form {
            Section {
                TextField("Phone number", text: $phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)

                SecureField("Password", text: $password)
                    .textContentType(.password)
            }

            if !message.isEmpty {
                Text(message)
                    .foregroundStyle(.red)
            }

            Button {
                Task {
                    await signIn()
                }
            } label: {
                HStack {
                    Spacer()
                    if isLoading {
                        ProgressView()
                        Text("Signing in...")
                    } else {
                        Text("Sign In")
                    }
                    Spacer()
                }
            }
            .disabled(
                isLoading ||
                phone.trimmingCharacters(in: .whitespaces).isEmpty ||
                password.isEmpty
            )

            Button("Create Account", action: onRegister)
                .disabled(isLoading)
        }
        .navigationTitle("Welcome Back")
    }

    private func signIn() async {
        isLoading = true
        message = ""

        defer {
            isLoading = false
        }

        do {
            try await appState.login(
                phone: phone,
                password: password
            )
        } catch {
            message = error.localizedDescription
        }
    }
}


// MARK: - Registration

struct RegisterView: View {
    @EnvironmentObject private var appState: AppState

    let onLogin: () -> Void

    @State private var fullName = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var password = ""
    @State private var pin = ""

    @State private var isLoading = false
    @State private var message = ""

    var body: some View {
        Form {
            Section("Personal Information") {
                TextField("Full Name", text: $fullName)
                    .textContentType(.name)

                TextField("Phone Number", text: $phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)

                TextField("Email Address", text: $email)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }

            Section("Security") {
                SecureField("Password (minimum 8 characters)", text: $password)
                    .textContentType(.newPassword)

                SecureField("4-digit Transaction PIN", text: $pin)
                    .keyboardType(.numberPad)
            }

            if !message.isEmpty {
                Text(message)
                    .foregroundStyle(.red)
            }

            Button {
                Task {
                    await createAccount()
                }
            } label: {
                HStack {
                    Spacer()

                    if isLoading {
                        ProgressView()
                        Text("Creating account...")
                    } else {
                        Text("Create Account")
                    }

                    Spacer()
                }
            }
            .disabled(
                isLoading ||
                fullName.trimmingCharacters(in: .whitespaces).isEmpty ||
                phone.isEmpty ||
                email.isEmpty ||
                password.count < 8 ||
                pin.count != 4 ||
                !pin.allSatisfy(\.isNumber)
            )
        }
        .navigationTitle("Create Account")
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Back", action: onLogin)
                    .disabled(isLoading)
            }
        }
    }

    private func createAccount() async {
        isLoading = true
        message = ""

        defer {
            isLoading = false
        }

        do {
            try await appState.register(
                fullName: fullName,
                phone: phone,
                email: email,
                password: password,
                transactionPIN: pin
            )

            // Registration saves the token.
            // RootView will automatically open MainView.
        } catch {
            message = error.localizedDescription
        }
    }
}
