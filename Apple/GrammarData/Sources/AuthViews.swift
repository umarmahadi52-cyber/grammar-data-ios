import SwiftUI

// MARK: - ROOT VIEW

struct RootView: View {

    @EnvironmentObject private var appState: AppState

    @AppStorage("onboarding_completed")
    private var onboardingCompleted = false
    @AppStorage("app_passcode_configured")
    private var passcodeConfigured = false
    @State private var isUnlocked = false
    @State private var showingFaceIDSetup = false

    var body: some View {
        Group {
            if !onboardingCompleted {
                OnboardingView { onboardingCompleted = true }
            } else if appState.token == nil {
                AuthView()
            } else if !passcodeConfigured || !AppPasscodeStore.isConfigured {
                PasscodeSetupView {
                    passcodeConfigured = true
                    showingFaceIDSetup = true
                }
            } else if showingFaceIDSetup {
                FaceIDSetupView {
                    showingFaceIDSetup = false
                    isUnlocked = true
                }
            } else if !isUnlocked {
                PasscodeLockView { isUnlocked = true }
            } else {
                MainView()
            }
        }
        .onChange(of: appState.token) { token in
            if token == nil {
                isUnlocked = false
                passcodeConfigured = AppPasscodeStore.isConfigured
            } else {
                isUnlocked = false
            }
        }
    }
}


// MARK: - ONBOARDING

struct OnboardingView: View {

    let onContinue: () -> Void

    var body: some View {
        ZStack {
            GDColor.deepTeal.ignoresSafeArea()

            VStack(spacing: 24) {

                Spacer()

                Image(systemName: "wallet.pass.fill")
                    .font(.system(size: 75))
                    .foregroundStyle(GDColor.warmAmber)

                Text("GRAMMAR DATA")
                    .font(.system(size: 29, weight: .black))
                    .foregroundStyle(.white)

                Text("Fast, Simple and Secure Digital Services")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)

                Spacer()

                VStack(alignment: .leading, spacing: 18) {
                    onboardingFeature(
                        "Buy Data",
                        icon: "antenna.radiowaves.left.and.right"
                    )
                    onboardingFeature(
                        "Buy Airtime",
                        icon: "phone.fill"
                    )
                    onboardingFeature(
                        "Secure Wallet",
                        icon: "lock.fill"
                    )
                }
                .padding(.horizontal, 28)

                Spacer()

                Button(action: onContinue) {
                    Text("GET STARTED")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(GDColor.deepTeal)
                        .frame(maxWidth: .infinity)
                        .frame(height: 55)
                        .background(GDColor.warmAmber)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal, 25)
                .padding(.bottom, 30)
            }
        }
    }

    private func onboardingFeature(
        _ title: String,
        icon: String
    ) -> some View {
        HStack(spacing: 15) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(GDColor.warmAmber)
                .frame(width: 42)

            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
        }
    }
}


// MARK: - AUTH VIEW

struct AuthView: View {

    @State private var showRegister = false

    var body: some View {
        NavigationStack {
            Group {
                if showRegister {
                    RegisterView {
                        showRegister = false
                    }
                } else {
                    LoginView {
                        showRegister = true
                    }
                }
            }
        }
    }
}


// MARK: - LOGIN

struct LoginView: View {

    @EnvironmentObject private var appState: AppState

    let onRegister: () -> Void

    @State private var phone = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var showPassword = false

    var body: some View {
        ZStack {
            GDColor.pageLight.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 22) {

                    authHeader

                    VStack(spacing: 16) {

                        authField(
                            title: "Phone Number",
                            icon: "phone.fill"
                        ) {
                            TextField("08012345678", text: $phone)
                                .keyboardType(.phonePad)
                        }

                        authField(
                            title: "Password",
                            icon: "lock.fill"
                        ) {
                            Group {
                                if showPassword {
                                    TextField("Enter password", text: $password)
                                } else {
                                    SecureField("Enter password", text: $password)
                                }
                            }
                        }

                        Toggle("Show password", isOn: $showPassword)
                            .font(.system(size: 12))
                            .tint(GDColor.deepTeal)

                        if !errorMessage.isEmpty {
                            Text(errorMessage)
                                .font(.system(size: 12))
                                .foregroundStyle(.red)
                        }

                        Button(action: login) {
                            HStack {
                                if isLoading {
                                    ProgressView()
                                        .tint(.white)
                                }

                                Text(isLoading ? "PLEASE WAIT..." : "SIGN IN")
                                    .font(.system(size: 14, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(GDColor.deepTeal)
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                        }
                        .disabled(isLoading)
                    }
                    .padding(22)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 22))

                    Button(action: onRegister) {
                        HStack(spacing: 5) {
                            Text("New to GRAMMAR DATA?")
                                .foregroundStyle(GDColor.muted)

                            Text("Create Account")
                                .foregroundStyle(GDColor.deepTeal)
                                .fontWeight(.bold)
                        }
                        .font(.system(size: 13))
                    }
                }
                .padding(22)
            }
        }
    }

    private var authHeader: some View {
        VStack(spacing: 12) {
            Image(systemName: "wallet.pass.fill")
                .font(.system(size: 55))
                .foregroundStyle(GDColor.deepTeal)

            Text("GRAMMAR DATA")
                .font(.system(size: 25, weight: .black))
                .foregroundStyle(GDColor.deepTeal)

            Text("Welcome back. Sign in to continue.")
                .font(.system(size: 13))
                .foregroundStyle(GDColor.muted)
        }
        .padding(.vertical, 25)
    }

    private func login() {
        errorMessage = ""

        guard !phone.isEmpty, !password.isEmpty else {
            errorMessage = "Enter your phone number and password."
            return
        }

        isLoading = true

        Task {
            do {
                try await appState.login(
                    phone: phone,
                    password: password
                )
            } catch {
                errorMessage = error.localizedDescription
            }

            isLoading = false
        }
    }
}


// MARK: - REGISTER

struct RegisterView: View {

    @EnvironmentObject private var appState: AppState

    let onLogin: () -> Void

    @State private var fullName = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var password = ""
    @State private var transactionPIN = ""

    @State private var isLoading = false
    @State private var errorMessage = ""

    var body: some View {
        ZStack {
            GDColor.pageLight.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 18) {

                    VStack(spacing: 9) {
                        Image(systemName: "person.crop.circle.badge.plus")
                            .font(.system(size: 52))
                            .foregroundStyle(GDColor.deepTeal)

                        Text("CREATE ACCOUNT")
                            .font(.system(size: 23, weight: .black))
                            .foregroundStyle(GDColor.deepTeal)

                        Text("Join GRAMMAR DATA today")
                            .font(.system(size: 13))
                            .foregroundStyle(GDColor.muted)
                    }
                    .padding(.vertical, 18)

                    VStack(spacing: 14) {

                        registerField("Full Name", icon: "person.fill") {
                            TextField("Your full name", text: $fullName)
                        }

                        registerField("Phone Number", icon: "phone.fill") {
                            TextField("08012345678", text: $phone)
                                .keyboardType(.phonePad)
                        }

                        registerField("Email Address", icon: "envelope.fill") {
                            TextField("example@email.com", text: $email)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                        }

                        registerField("Password", icon: "lock.fill") {
                            SecureField("Minimum 8 characters", text: $password)
                        }

                        registerField("Transaction PIN", icon: "key.fill") {
                            SecureField("Enter 4-digit PIN", text: $transactionPIN)
                                .keyboardType(.numberPad)
                                .onChange(of: transactionPIN) { value in
                                    transactionPIN = String(
                                        value.filter(\.isNumber).prefix(4)
                                    )
                                }
                        }

                        Text("Your Transaction PIN is used to authorize purchases. Keep it private.")
                            .font(.system(size: 11))
                            .foregroundStyle(GDColor.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if !errorMessage.isEmpty {
                            Text(errorMessage)
                                .font(.system(size: 12))
                                .foregroundStyle(.red)
                        }

                        Button(action: register) {
                            HStack {
                                if isLoading {
                                    ProgressView().tint(.white)
                                }

                                Text(isLoading ? "CREATING ACCOUNT..." : "CREATE ACCOUNT")
                                    .font(.system(size: 13, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(GDColor.deepTeal)
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                        }
                        .disabled(isLoading)
                    }
                    .padding(20)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 22))

                    Button(action: onLogin) {
                        Text("Already have an account? Sign In")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(GDColor.deepTeal)
                    }
                    .padding(.bottom, 25)
                }
                .padding(20)
            }
        }
    }

    private func register() {

        errorMessage = ""

        guard !fullName.isEmpty,
              !phone.isEmpty,
              !email.isEmpty,
              !password.isEmpty,
              transactionPIN.count == 4 else {
            errorMessage = "Please complete all fields. Transaction PIN must be 4 digits."
            return
        }

        guard password.count >= 8 else {
            errorMessage = "Password must contain at least 8 characters."
            return
        }

        isLoading = true

        Task {
            do {
                try await appState.register(
                    fullName: fullName,
                    phone: phone,
                    email: email,
                    password: password,
                    transactionPIN: transactionPIN
                )
            } catch {
                errorMessage = error.localizedDescription
            }

            isLoading = false
        }
    }
}


// MARK: - REUSABLE FIELDS

@ViewBuilder
private func authField<Content: View>(
    title: String,
    icon: String,
    @ViewBuilder content: () -> Content
) -> some View {
    VStack(alignment: .leading, spacing: 8) {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(GDColor.ink)

        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(GDColor.deepTeal)

            content()
                .font(.system(size: 14))
        }
        .padding(15)
        .background(GDColor.pageLight)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
@ViewBuilder
private func registerField<Content: View>(
    _ title: String,
    icon: String,
    @ViewBuilder content: () -> Content
) -> some View {
    VStack(alignment: .leading, spacing: 7) {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(GDColor.ink)

        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(GDColor.deepTeal)

            content()
                .font(.system(size: 14))
        }
        .padding(14)
        .background(GDColor.pageLight)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
