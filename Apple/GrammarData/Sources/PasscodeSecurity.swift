import SwiftUI
import LocalAuthentication
import CryptoKit

// MARK: - App Passcode Storage

enum AppPasscodeStore {
    private static let key = "grammar_data_app_passcode_hash"
    static let biometricKey = "grammar_data_face_id_enabled"

    static var isConfigured: Bool {
        KeychainStore.load(key) != nil
    }

    static func save(_ passcode: String) -> Bool {
        let digest = SHA256.hash(data: Data(passcode.utf8))
        let value = digest.map { String(format: "%02x", $0) }.joined()
        return KeychainStore.save(value, for: key)
    }

    static func verify(_ passcode: String) -> Bool {
        guard let stored = KeychainStore.load(key) else { return false }
        let digest = SHA256.hash(data: Data(passcode.utf8))
        let value = digest.map { String(format: "%02x", $0) }.joined()
        return stored == value
    }
}

// MARK: - Create and Confirm Passcode

struct PasscodeSetupView: View {
    let onComplete: () -> Void

    @State private var passcode = ""
    @State private var confirmation = ""
    @State private var isConfirming = false
    @State private var errorMessage = ""

    private var currentValue: Binding<String> {
        isConfirming ? $confirmation : $passcode
    }

    var body: some View {
        ZStack {
            GDColor.pageLight.ignoresSafeArea()
            VStack(spacing: 24) {
                Spacer()
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 58))
                    .foregroundStyle(GDColor.deepTeal)
                Text(isConfirming ? "CONFIRM APP PASSCODE" : "CREATE APP PASSCODE")
                    .font(.system(size: 21, weight: .black))
                    .foregroundStyle(GDColor.deepTeal)
                Text(isConfirming ? "Enter the same 4-digit passcode again." : "Create a 4-digit passcode to protect your app.")
                    .font(.system(size: 13))
                    .foregroundStyle(GDColor.muted)
                    .multilineTextAlignment(.center)
                HStack(spacing: 18) {
                    ForEach(0..<4, id: \.self) { index in
                        Circle()
                            .fill(index < currentValue.wrappedValue.count ? GDColor.deepTeal : Color.gray.opacity(0.25))
                            .frame(width: 15, height: 15)
                    }
                }
                SecureField("4-digit passcode", text: currentValue)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 1))
                    .frame(width: 1, height: 1)
                    .opacity(0.01)
                    .onChange(of: currentValue.wrappedValue) { value in
                        let digits = String(value.filter(\.isNumber).prefix(4))
                        if isConfirming { confirmation = digits } else { passcode = digits }
                        if digits.count == 4 { processEntry() }
                    }
                if !errorMessage.isEmpty {
                    Text(errorMessage).font(.system(size: 12)).foregroundStyle(.red)
                }
                numberPad
                Spacer()
            }
            .padding(28)
        }
    }

    private var numberPad: some View {
        VStack(spacing: 14) {
            ForEach([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["", "0", "⌫"]], id: \.self) { row in
                HStack(spacing: 18) {
                    ForEach(row, id: \.self) { item in
                        Button {
                            if item == "⌫" {
                                if isConfirming { confirmation = String(confirmation.dropLast()) }
                                else { passcode = String(passcode.dropLast()) }
                            } else if !item.isEmpty {
                                if isConfirming, confirmation.count < 4 { confirmation.append(item) }
                                else if !isConfirming, passcode.count < 4 { passcode.append(item) }
                                if currentValue.wrappedValue.count == 4 { processEntry() }
                            }
                        } label: {
                            Text(item).font(.system(size: 23, weight: .semibold))
                                .foregroundStyle(GDColor.deepTeal)
                                .frame(width: 68, height: 58)
                                .background(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .disabled(item.isEmpty)
                    }
                }
            }
        }
    }

    private func processEntry() {
        errorMessage = ""
        if !isConfirming {
            isConfirming = true
        } else if passcode == confirmation {
            guard AppPasscodeStore.save(passcode) else {
                errorMessage = "Could not securely save passcode. Please try again."
                confirmation = ""
                return
            }
            onComplete()
        } else {
            confirmation = ""
            errorMessage = "Passcodes do not match. Try again."
        }
    }
}

// MARK: - Face ID Setup

struct FaceIDSetupView: View {
    let onComplete: () -> Void
    @State private var message = "Use Face ID for faster and secure access to GRAMMAR DATA."
    @State private var isBusy = false

    var body: some View {
        ZStack {
            GDColor.pageLight.ignoresSafeArea()
            VStack(spacing: 22) {
                Spacer()
                Image(systemName: "faceid")
                    .font(.system(size: 76))
                    .foregroundStyle(GDColor.deepTeal)
                Text("ENABLE FACE ID")
                    .font(.system(size: 23, weight: .black))
                    .foregroundStyle(GDColor.deepTeal)
                Text(message)
                    .font(.system(size: 14))
                    .foregroundStyle(GDColor.muted)
                    .multilineTextAlignment(.center)
                Button(action: enableFaceID) {
                    HStack {
                        if isBusy { ProgressView().tint(.white) }
                        Text("ENABLE FACE ID")
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity).frame(height: 54)
                    .background(GDColor.deepTeal)
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                }
                .disabled(isBusy)
                Button("Skip for Now", action: onComplete)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(GDColor.deepTeal)
                Spacer()
            }
            .padding(28)
        }
    }

    private func enableFaceID() {
        isBusy = true
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            message = error?.localizedDescription ?? "Face ID is not available on this device."
            isBusy = false
            return
        }
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Enable Face ID to unlock GRAMMAR DATA") { success, authError in
            DispatchQueue.main.async {
                isBusy = false
                if success {
                    UserDefaults.standard.set(true, forKey: AppPasscodeStore.biometricKey)
                    onComplete()
                } else {
                    message = authError?.localizedDescription ?? "Face ID setup was not completed."
                }
            }
        }
    }
}

// MARK: - App Lock

struct PasscodeLockView: View {
    let onUnlock: () -> Void
    @State private var passcode = ""
    @State private var message = "Enter your 4-digit app passcode."
    @State private var isBusy = false

    var body: some View {
        ZStack {
            GDColor.pageLight.ignoresSafeArea()
            VStack(spacing: 24) {
                Spacer()
                Image(systemName: "lock.fill").font(.system(size: 58)).foregroundStyle(GDColor.deepTeal)
                Text("GRAMMAR DATA").font(.system(size: 24, weight: .black)).foregroundStyle(GDColor.deepTeal)
                Text("APP LOCK").font(.system(size: 14, weight: .bold)).foregroundStyle(GDColor.muted)
                HStack(spacing: 18) {
                    ForEach(0..<4, id: \.self) { index in
                        Circle().fill(index < passcode.count ? GDColor.deepTeal : Color.gray.opacity(0.25)).frame(width: 15, height: 15)
                    }
                }
                Text(message).font(.system(size: 12)).foregroundStyle(message == "Incorrect passcode. Try again." ? .red : GDColor.muted)
                numberPad
                if UserDefaults.standard.bool(forKey: AppPasscodeStore.biometricKey) {
                    Button(action: unlockWithBiometrics) {
                        Label("Unlock with Face ID", systemImage: "faceid")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(GDColor.deepTeal)
                    }
                    .disabled(isBusy)
                }
                Spacer()
            }
            .padding(28)
        }
    }

    private var numberPad: some View {
        VStack(spacing: 14) {
            ForEach([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["", "0", "⌫"]], id: \.self) { row in
                HStack(spacing: 18) {
                    ForEach(row, id: \.self) { item in
                        Button {
                            if item == "⌫" { passcode = String(passcode.dropLast()) }
                            else if !item.isEmpty && passcode.count < 4 {
                                passcode.append(item)
                                if passcode.count == 4 { verifyPasscode() }
                            }
                        } label: {
                            Text(item).font(.system(size: 23, weight: .semibold)).foregroundStyle(GDColor.deepTeal)
                                .frame(width: 68, height: 58).background(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .disabled(item.isEmpty || isBusy)
                    }
                }
            }
        }
    }

    private func verifyPasscode() {
        if AppPasscodeStore.verify(passcode) { onUnlock() }
        else { passcode = ""; message = "Incorrect passcode. Try again." }
    }

    private func unlockWithBiometrics() {
        isBusy = true
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            message = error?.localizedDescription ?? "Face ID is unavailable. Use your passcode."
            isBusy = false
            return
        }
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Unlock GRAMMAR DATA") { success, authError in
            DispatchQueue.main.async {
                isBusy = false
                if success { onUnlock() }
                else { message = authError?.localizedDescription ?? "Face ID failed. Use your passcode." }
            }
        }
    }
}
