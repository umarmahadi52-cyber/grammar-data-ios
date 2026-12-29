import SwiftUI

struct ChangePasswordView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var current = ""
    @State private var newPassword = ""
    @State private var confirm = ""
    @State private var busy = false
    @State private var alert = false
    @State private var message = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Current Password") { SecureField("Current password", text: $current) }
                Section("New Password") {
                    SecureField("New password (minimum 8 characters)", text: $newPassword)
                    SecureField("Confirm new password", text: $confirm)
                }
                Button {
                    Task { await submit() }
                } label: {
                    if busy { ProgressView() } else { Text("Update Password").frame(maxWidth: .infinity) }
                }.disabled(busy || current.isEmpty || newPassword.count < 8 || confirm.isEmpty)
            }
            .navigationTitle("Change Password")
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Close") { dismiss() } } }
            .alert("GRAMMAR DATA", isPresented: $alert) {
                Button("OK") { if message.localizedCaseInsensitiveContains("changed") { dismiss() } }
            } message: { Text(message) }
        }
    }

    private func submit() async {
        guard newPassword == confirm else { message = "New passwords do not match."; alert = true; return }
        guard let token = appState.token else { message = "Please log in again."; alert = true; return }
        busy = true; defer { busy = false }
        do { message = try await AccountSecurityClient.changePassword(token: token, current: current, new: newPassword) }
        catch { message = error.localizedDescription }
        alert = true
    }
}

struct ChangeTransactionPINView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var current = ""
    @State private var newPIN = ""
    @State private var confirm = ""
    @State private var busy = false
    @State private var alert = false
    @State private var message = ""

    var body: some View {
        NavigationStack {
            pinForm
        }
    }

    private var pinForm: some View {
        Form {
            Section("Current PIN") {
                SecureField("4-digit current PIN", text: $current)
                    .keyboardType(.numberPad)
            }
            Section("New PIN") {
                SecureField("4-digit new PIN", text: $newPIN)
                    .keyboardType(.numberPad)
                SecureField("Confirm new PIN", text: $confirm)
                    .keyboardType(.numberPad)
            }
            Button(action: submitPINChange) {
                if busy {
                    ProgressView()
                } else {
                    Text("Update Transaction PIN")
                        .frame(maxWidth: .infinity)
                }
            }
            .disabled(busy || current.count != 4 || newPIN.count != 4 || confirm.count != 4)
        }
        .navigationTitle("Change Transaction PIN")
        .toolbar { closeToolbar }
        .alert(isPresented: $alert, content: makePINAlert)
        .onChange(of: current, perform: updateCurrentPIN)
        .onChange(of: newPIN, perform: updateNewPIN)
        .onChange(of: confirm, perform: updateConfirmationPIN)
    }

    @ToolbarContentBuilder
    private var closeToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("Close", action: closeView)
        }
    }

    private func closeView() {
        dismiss()
    }

    private func submitPINChange() {
        Task { await submit() }
    }

    private func updateCurrentPIN(_ value: String) {
        current = sanitizedPIN(value)
    }

    private func updateNewPIN(_ value: String) {
        newPIN = sanitizedPIN(value)
    }

    private func updateConfirmationPIN(_ value: String) {
        confirm = sanitizedPIN(value)
    }

    private func sanitizedPIN(_ value: String) -> String {
        String(value.filter(\.isNumber).prefix(4))
    }

    private func submit() async {
        guard newPIN == confirm else { message = "New PINs do not match."; alert = true; return }
        guard current != newPIN else { message = "New PIN must be different from current PIN."; alert = true; return }
        guard let token = appState.token else { message = "Please log in again."; alert = true; return }
        busy = true; defer { busy = false }
        do { message = try await TransactionSecurityClient.changePIN(token: token, current: current, new: newPIN) }
        catch { message = error.localizedDescription }
        alert = true
    }

    private func makePINAlert() -> Alert {
        Alert(
            title: Text("GRAMMAR DATA"),
            message: Text(message),
            dismissButton: .default(Text("OK"), action: dismissAfterAlert)
        )
    }

    private func dismissAfterAlert() {
        if message.localizedCaseInsensitiveContains("changed") {
            dismiss()
        }
    }
}

struct DeleteAccountView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let onDeleted: () -> Void
    @State private var password = ""
    @State private var busy = false
    @State private var alert = false
    @State private var message = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("This action permanently deletes your GRAMMAR DATA account. It cannot be undone.")
                        .foregroundStyle(.red)
                    SecureField("Confirm with your password", text: $password)
                }
                Button("Permanently Delete Account", role: .destructive) {
                    Task { await submit() }
                }.disabled(password.isEmpty || busy)
            }
            .navigationTitle("Delete Account")
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } } }
            .alert("GRAMMAR DATA", isPresented: $alert) {
                Button("OK") { if message.localizedCaseInsensitiveContains("deleted") { onDeleted(); dismiss() } }
            } message: { Text(message) }
        }
    }

    private func submit() async {
        guard let token = appState.token else { message = "Please log in again."; alert = true; return }
        busy = true; defer { busy = false }
        do { message = try await AccountSecurityClient.deleteAccount(token: token, password: password) }
        catch { message = error.localizedDescription }
        alert = true
    }
}
