import SwiftUI
import LocalAuthentication

// MARK: - ROOT VIEW

struct RootView: View {

    @EnvironmentObject private var appState: AppState

    @AppStorage("onboarding_completed")
    private var onboardingCompleted = false

    @AppStorage("face_id_enabled")
    private var faceIDEnabled = false

    @State private var isUnlocked = false
    @State private var showFaceIDSetup = false
    @State private var passcodeSetupComplete = false

    private var savedPasscode: String? {
        KeychainStore.load("grammar_data_app_passcode")
    }

    private var shouldOfferFaceID: Bool {
        #if os(iOS)
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            error: &error
        )
        #else
        return false
        #endif
    }

    var body: some View {
        Group {
            if !onboardingCompleted {
                OnboardingView {
                    onboardingCompleted = true
                }
            } else if appState.token == nil {
                AuthView()
            } else if savedPasscode == nil && !passcodeSetupComplete {
                PasscodeSetupView {
                    #if os(iOS)
                    showFaceIDSetup = true
                    #else
                    isUnlocked = true
                    #endif
                    passcodeSetupComplete = true
                }
            } else if showFaceIDSetup {
                FaceIDSetupView {
                    showFaceIDSetup = false
                    isUnlocked = true
                }
            } else if !isUnlocked {
                PasscodeLockView(
                    faceIDEnabled: shouldOfferFaceID,
                    onUnlock: {
                        isUnlocked = true
                    }
                )
            } else {
                MainView()
            }
        }
        .onChange(of: appState.token) { _ in
            isUnlocked = false
            showFaceIDSetup = false
            passcodeSetupComplete = false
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

                        Text("Your Transaction PIN is different from your App Passcode.")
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


// MARK: - PASSCODE SETUP

struct PasscodeSetupView: View {

    let onContinue: () -> Void

    @State private var firstPasscode = ""
    @State private var confirmPasscode = ""
    @State private var confirming = false
    @State private var errorMessage = ""
    @State private var didSubmit = false

    private var currentPasscode: String {
        confirming ? confirmPasscode : firstPasscode
    }

    var body: some View {
        passcodeLayout(
            title: confirming ? "Confirm Passcode" : "Create App Passcode",
            subtitle: confirming
                ? "Enter the same 4-digit passcode again."
                : "Create a 4-digit passcode to protect your app."
        )
    }

    private func passcodeLayout(
        title: String,
        subtitle: String
    ) -> some View {
        ZStack {
            GDColor.deepTeal.ignoresSafeArea()

            VStack(spacing: 25) {

                Spacer()

                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 58))
                    .foregroundStyle(GDColor.warmAmber)

                Text(title)
                    .font(.system(size: 23, weight: .bold))
                    .foregroundStyle(.white)

                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)

                passcodeDots(currentPasscode.count)

                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .font(.system(size: 12))
                        .foregroundStyle(GDColor.warmAmber)
                }

                keypad { digit in
                    addDigit(digit)
                } onDelete: {
                    deleteDigit()
                }

                Button("CONTINUE") {
                    submitPasscode()
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(GDColor.deepTeal)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(GDColor.warmAmber)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .disabled(currentPasscode.count != 4)

                Spacer()
            }
            .padding(28)
        }
    }

    private func addDigit(_ digit: String) {
        guard !didSubmit, currentPasscode.count < 4 else { return }

        if confirming {
            confirmPasscode += digit
        } else {
            firstPasscode += digit
        }

        if currentPasscode.count == 4 {
            if confirming {
                didSubmit = true
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 100_000_000)
                    submitPasscode()
                }
            } else {
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 100_000_000)
                    submitPasscode()
                }
            }
        }
    }

    private func deleteDigit() {
        if confirming {
            if !confirmPasscode.isEmpty {
                confirmPasscode.removeLast()
            }
        } else if !firstPasscode.isEmpty {
            firstPasscode.removeLast()
        }
    }

    private func submitPasscode() {

        if !confirming {
            confirming = true
            errorMessage = ""
            return
        }

        guard firstPasscode == confirmPasscode else {
            firstPasscode = ""
            confirmPasscode = ""
            confirming = false
            didSubmit = false
            errorMessage = "Passcodes do not match. Create it again."
            return
        }

        guard KeychainStore.save(
            firstPasscode,
            for: "grammar_data_app_passcode"
        ) else {
            errorMessage = "Could not save passcode securely. Try again."
            return
        }

        onContinue()
    }
}


// MARK: - FACE ID SETUP

struct FaceIDSetupView: View {

    @AppStorage("face_id_enabled")
    private var faceIDEnabled = false

    let onContinue: () -> Void

    @State private var message = ""
    @State private var isLoading = false

    var body: some View {
        ZStack {
            GDColor.deepTeal.ignoresSafeArea()

            VStack(spacing: 24) {

                Spacer()

                Image(systemName: "faceid")
                    .font(.system(size: 85))
                    .foregroundStyle(GDColor.warmAmber)

                Text("Enable Face ID")
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(.white)

                Text("Use Face ID to unlock GRAMMAR DATA securely.")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)

                if !message.isEmpty {
                    Text(message)
                        .font(.system(size: 12))
                        .foregroundStyle(GDColor.warmAmber)
                }

                Button(action: enableFaceID) {
                    HStack {
                        if isLoading {
                            ProgressView().tint(GDColor.deepTeal)
                        }

                        Text("ENABLE FACE ID")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundStyle(GDColor.deepTeal)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(GDColor.warmAmber)
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                }
                .disabled(isLoading)

                Button("SKIP FOR NOW") {
                    faceIDEnabled = false
                    onContinue()
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)

                Spacer()
            }
            .padding(28)
        }
        .onAppear {
            let context = LAContext()
            var error: NSError?

            guard context.canEvaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                error: &error
            ) else {
                faceIDEnabled = false
                onContinue()
                return
            }
        }
    }

    private func enableFaceID() {

        isLoading = true
        message = ""

        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            error: &error
        ) else {
            message = error?.localizedDescription ?? "Face ID is unavailable."
            isLoading = false
            return
        }

        context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: "Unlock GRAMMAR DATA"
        ) { success, authenticationError in

            DispatchQueue.main.async {

                isLoading = false

                if success {
                    faceIDEnabled = true
                    onContinue()
                } else {
                    message = authenticationError?.localizedDescription
                        ?? "Face ID verification failed."
                }
            }
        }
    }
}


// MARK: - PASSCODE LOCK

struct PasscodeLockView: View {

    let faceIDEnabled: Bool
    let onUnlock: () -> Void

    @State private var enteredPasscode = ""
    @State private var errorMessage = ""

    var body: some View {
        ZStack {
            GDColor.deepTeal.ignoresSafeArea()

            VStack(spacing: 24) {

                Spacer()

                Image(systemName: "lock.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(GDColor.warmAmber)

                Text("GRAMMAR DATA")
                    .font(.system(size: 24, weight: .black))
                    .foregroundStyle(.white)

                Text("Enter your App Passcode")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.8))

                passcodeDots(enteredPasscode.count)

                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .font(.system(size: 12))
                        .foregroundStyle(GDColor.warmAmber)
                }

                keypad { digit in
                    addDigit(digit)
                } onDelete: {
                    if !enteredPasscode.isEmpty {
                        enteredPasscode.removeLast()
                    }
                }

                if faceIDEnabled {
                    Button {
                        authenticateFaceID()
                    } label: {
                        Label("Unlock with Face ID", systemImage: "faceid")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(GDColor.warmAmber)
                    }
                }

                Spacer()
            }
            .padding(28)
        }
        .onAppear {
            if faceIDEnabled {
                authenticateFaceID()
            }
        }
    }

    private func addDigit(_ digit: String) {

        guard enteredPasscode.count < 4 else { return }

        enteredPasscode += digit

        if enteredPasscode.count == 4 {
            verifyPasscode()
        }
    }

    private func verifyPasscode() {

        let saved = KeychainStore.load(
            "grammar_data_app_passcode"
        )

        if enteredPasscode == saved {
            onUnlock()
        } else {
            enteredPasscode = ""
            errorMessage = "Incorrect passcode. Try again."
        }
    }

    private func authenticateFaceID() {

        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            error: &error
        ) else {
            errorMessage = "Face ID is unavailable. Enter your passcode."
            return
        }

        context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: "Unlock GRAMMAR DATA"
        ) { success, authenticationError in

            DispatchQueue.main.async {

                if success {
                    onUnlock()
                } else {
                    errorMessage = authenticationError?.localizedDescription
                        ?? "Face ID failed. Enter your passcode."
                }
            }
        }
    }
}


// MARK: - SHARED PASSCODE COMPONENTS

private func passcodeDots(_ count: Int) -> some View {

    HStack(spacing: 19) {
        ForEach(0..<4, id: \.self) { index in
            Circle()
                .fill(
                    index < count
                    ? GDColor.warmAmber
                    : Color.white.opacity(0.25)
                )
                .frame(width: 14, height: 14)
        }
    }
    .padding(.vertical, 12)
}


private func keypad(
    onDigit: @escaping (String) -> Void,
    onDelete: @escaping () -> Void
) -> some View {

    let rows = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"],
        ["", "0", "delete.left"]
    ]

    return VStack(spacing: 13) {

        ForEach(0..<4, id: \.self) { row in

            HStack(spacing: 25) {

                ForEach(0..<3, id: \.self) { column in

                    let value = rows[row][column]

                    Button {

                        if value == "delete.left" {
                            onDelete()
                        } else if !value.isEmpty {
                            onDigit(value)
                        }

                    } label: {

                        Group {
                            if value == "delete.left" {
                                Image(systemName: "delete.left")
                                    .font(.system(size: 23))
                            } else {
                                Text(value)
                                    .font(.system(size: 24, weight: .medium))
                            }
                        }
                        .foregroundStyle(.white)
                        .frame(width: 65, height: 55)
                        .background(Color.white.opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 15))
                    }
                    .buttonStyle(.plain)
                    .disabled(value.isEmpty)
                }
            }
        }
    }
}
