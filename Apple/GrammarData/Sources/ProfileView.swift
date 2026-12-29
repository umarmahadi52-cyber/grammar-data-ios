import SwiftUI
import PhotosUI
import UIKit

struct ProfileView: View {
    @EnvironmentObject private var appState: AppState
    @AppStorage("grammar_data_dark_mode") private var isDarkMode = false

    @State private var selectedPhoto: PhotosPickerItem?
    @State private var isUploading = false
    @State private var vendorStatus = "none"
    @State private var apiKey = ""
    @State private var apiSecret = ""
    @State private var showCredentials = false
    @State private var showLogout = false
    @State private var showDelete = false
    @State private var showChangePassword = false
    @State private var showChangePIN = false
    @State private var showDocs = false
    @State private var showMessage = false
    @State private var message = ""
    @State private var securityMethod = "pin"
    @State private var biometricEnabled = false
    @State private var busy = false

    private var page: Color { isDarkMode ? GDColor.darkPage : Color(hex: "F4F6F3") }
    private var card: Color { isDarkMode ? GDColor.darkCard : .white }
    private var ink: Color { isDarkMode ? .white : Color(hex: "19343A") }
    private var muted: Color { isDarkMode ? Color(hex: "B6C7C9") : Color(hex: "7C8B8D") }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    profileHeader

                    sectionTitle("Personal Information")
                    sectionCard {
                        infoRow("Full Name", appState.userName, icon: "person")
                        Divider()
                        infoRow("Phone Number", appState.userPhone, icon: "phone")
                        Divider()
                        infoRow("Email Address", appState.userEmail.isEmpty ? "Not provided" : appState.userEmail, icon: "envelope")
                    }

                    sectionTitle("Transaction Security")
                    Text("Choose how to authorize Data and Airtime purchases.")
                        .font(.system(size: 12))
                        .foregroundStyle(muted)
                        .padding(.top, -14)
                    transactionSecurityCard

                    sectionTitle("Vendor Program")
                    vendorCard

                    sectionTitle("Account Settings")
                    VStack(spacing: 9) {
                        menuItem("Change Password", detail: "Update your account password", icon: "lock") {
                            showChangePassword = true
                        }
                        menuItem("Change Transaction PIN", detail: "Keep your account secure", icon: "key") {
                            showChangePIN = true
                        }
                        menuItem("Notifications", detail: "Manage your notifications", icon: "bell") {
                            message = "iOS push notification settings will be available after Apple Push Notification service is connected."
                            showMessage = true
                        }
                        menuItem("Terms of Service", detail: "Read our terms and conditions", icon: "doc.text") {
                            openWeb("https://grammardata.com.ng/terms")
                        }
                        menuItem("Privacy Policy", detail: "Learn how we collect and use your data", icon: "hand.raised") {
                            openWeb("https://grammardata.com.ng/privacy")
                        }
                        menuItem("Check for Updates", detail: "App Version 1.0 • Check latest version", icon: "arrow.down.circle") {
                            openWeb("https://apps.apple.com/")
                        }
                    }

                    Button { showLogout = true } label: {
                        Label("Log Out", systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color(hex: "D32F2F"))
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color(hex: "FFEEEE"))
                            .clipShape(RoundedRectangle(cornerRadius: 17))
                    }
                    .buttonStyle(.plain)

                    Button { showDelete = true } label: {
                        Label("Delete Account Permanently", systemImage: "trash")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color(hex: "C62828"))
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color(hex: "FFEBEE"))
                            .clipShape(RoundedRectangle(cornerRadius: 17))
                    }
                    .buttonStyle(.plain)
                    .padding(.bottom, 18)
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
            }
            .background(page.ignoresSafeArea())
            .navigationTitle("My Profile")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { isDarkMode.toggle() } label: {
                        Image(systemName: isDarkMode ? "sun.max.fill" : "moon.fill")
                            .foregroundStyle(GDColor.warmAmber)
                    }
                }
            }
            .task { await refreshAll() }
            .onChange(of: selectedPhoto) { item in
                guard let item else { return }
                Task { await uploadPhoto(item) }
            }
            .confirmationDialog("Are you sure you want to log out?", isPresented: $showLogout) {
                Button("Log Out", role: .destructive) { appState.logout() }
                Button("Cancel", role: .cancel) {}
            }
            .alert("GRAMMAR DATA", isPresented: $showMessage) {
                Button("OK", role: .cancel) {}
            } message: { Text(message) }
            .sheet(isPresented: $showChangePassword) { ChangePasswordView() }
            .sheet(isPresented: $showChangePIN) { ChangeTransactionPINView() }
            .sheet(isPresented: $showDocs) { VendorApiDocumentationView() }
            .sheet(isPresented: $showDelete) { DeleteAccountView { appState.logout() } }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }

    private var profileHeader: some View {
        let name = appState.userName
        let imageURL = appState.profileImageURL
        let initial = String(name.trimmingCharacters(in: .whitespaces).prefix(1)).uppercased()
        return VStack(spacing: 11) {
            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                ZStack(alignment: .bottomTrailing) {
                    AsyncImage(url: URL(string: imageURL)) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        Circle()
                            .fill(.white)
                            .overlay(
                                Text(initial.isEmpty ? "G" : initial)
                                    .font(.system(size: 35, weight: .heavy))
                                    .foregroundStyle(GDColor.deepTeal)
                            )
                    }
                    .frame(width: 86, height: 86)
                    .clipShape(Circle())
                    Circle()
                        .fill(GDColor.warmAmber)
                        .frame(width: 29, height: 29)
                        .overlay(Image(systemName: "camera.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(GDColor.deepTeal))
                }
            }
            .buttonStyle(.plain)

            if isUploading { ProgressView("Uploading photo…").tint(.white) }
            Text(name)
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
            Text("GRAMMAR DATA MEMBER")
                .font(.system(size: 11, weight: .heavy))
                .tracking(1)
                .foregroundStyle(.white.opacity(0.82))
            Text("Tap your photo to update it")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.75))
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(GDColor.deepTeal)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.08), radius: 5, y: 3)
    }

    private var transactionSecurityCard: some View {
        sectionCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Current authorization method")
                        .font(.system(size: 12))
                        .foregroundStyle(muted)
                    Text(securityMethod == "biometric" && biometricEnabled ? "Face ID / Biometric" : "4-digit PIN")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(ink)
                }
                Spacer()
                Button { Task { await loadSecurity() } } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(GDColor.deepTeal)
                }
                .disabled(busy)
            }
            Divider()
            securityAction("Use 4-digit PIN", icon: "number") { Task { await choosePIN() } }
            Divider()
            securityAction("Enable Face ID / Biometric", icon: "faceid") { Task { await enableFaceID() } }
                .disabled(busy)
            Divider()
            securityAction("Disable Biometric", icon: "hand.raised.slash", isDestructive: true) { Task { await disableFaceID() } }
                .disabled(busy || !biometricEnabled)
            Divider()
            securityAction("Change Transaction PIN", icon: "key.horizontal") { showChangePIN = true }
            if busy { ProgressView().frame(maxWidth: .infinity) }
        }
    }

    private var vendorCard: some View {
        sectionCard {
            Text("GRAMMAR DATA Vendor")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(ink)
            Text("Use your Vendor API credentials to connect your own app or website.")
                .font(.system(size: 12))
                .foregroundStyle(muted)
            HStack(spacing: 8) {
                Circle().fill(vendorStatus == "vendor" ? Color.green : GDColor.warmAmber).frame(width: 9, height: 9)
                Text(vendorStatus == "vendor" ? "Vendor account approved" : vendorStatus == "pending" ? "Request pending" : vendorStatus == "revoked" || vendorStatus == "rejected" ? "Vendor access \(vendorStatus)" : "Not a vendor")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(ink)
                Spacer()
                Button { Task { await loadVendorStatus() } } label: {
                    Image(systemName: "arrow.clockwise").foregroundStyle(GDColor.deepTeal)
                }
            }
            if vendorStatus == "vendor" {
                Button { Task { await loadCredentials() } } label: {
                    Label("View API Credentials", systemImage: "key.fill")
                        .frame(maxWidth: .infinity).padding(.vertical, 9)
                }
                .buttonStyle(.borderedProminent).tint(GDColor.deepTeal)
                if !apiKey.isEmpty {
                    credentialRow("API Key", value: apiKey)
                    credentialRow("API Secret", value: apiSecret)
                    Toggle("Show credentials", isOn: $showCredentials).tint(GDColor.deepTeal)
                    Text("Keep these credentials private. Never share them publicly.")
                        .font(.system(size: 11)).foregroundStyle(Color(hex: "9A5A00"))
                }
                Button { showDocs = true } label: {
                    Label("API URLs & Documentation", systemImage: "doc.text")
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.bordered)
                .tint(GDColor.deepTeal)
            } else if vendorStatus == "pending" {
                Text("Your request is waiting for Admin approval.")
                    .font(.system(size: 12)).foregroundStyle(muted)
            } else if vendorStatus == "revoked" || vendorStatus == "rejected" {
                Text("Contact Admin if you need assistance.")
                    .font(.system(size: 12)).foregroundStyle(muted)
            } else {
                Text("Apply to become a GRAMMAR DATA Vendor.")
                    .font(.system(size: 12)).foregroundStyle(muted)
                Button { Task { await requestVendor() } } label: {
                    Label("Become a Vendor", systemImage: "person.badge.plus")
                        .frame(maxWidth: .infinity).padding(.vertical, 9)
                }
                .buttonStyle(.borderedProminent).tint(GDColor.deepTeal)
            }
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 18, weight: .bold))
            .foregroundStyle(ink)
            .padding(.bottom, -10)
    }

    private func sectionCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 13, content: content)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(card)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .shadow(color: .black.opacity(isDarkMode ? 0 : 0.035), radius: 4, y: 2)
    }

    private func infoRow(_ title: String, _ value: String, icon: String) -> some View {
        HStack(spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(GDColor.deepTeal)
                .frame(width: 27)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 12)).foregroundStyle(muted)
                Text(value).font(.system(size: 14, weight: .bold)).foregroundStyle(ink)
            }
            Spacer(minLength: 0)
        }
    }

    private func securityAction(_ title: String, icon: String, isDestructive: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 11) {
                Image(systemName: icon).frame(width: 22)
                Text(title).font(.system(size: 13, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(isDestructive ? Color.red : ink)
            .padding(.vertical, 3)
        }
        .buttonStyle(.plain)
    }

    private func menuItem(_ title: String, detail: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(GDColor.deepTeal)
                    .frame(width: 42, height: 42)
                    .background(Color(hex: "E3F2E9"))
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.system(size: 14, weight: .bold)).foregroundStyle(ink)
                    Text(detail).font(.system(size: 11)).foregroundStyle(muted)
                }
                Spacer(minLength: 3)
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundStyle(GDColor.deepTeal)
            }
            .padding(13)
            .background(card)
            .clipShape(RoundedRectangle(cornerRadius: 17))
        }
        .buttonStyle(.plain)
    }

    private func credentialRow(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.system(size: 12, weight: .bold)).foregroundStyle(muted)
            HStack {
                Text(showCredentials ? value : String(repeating: "•", count: min(value.count, 22)))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(ink)
                    .textSelection(.enabled)
                Spacer()
                Button {
                    UIPasteboard.general.string = value
                    message = "\(title) copied."
                    showMessage = true
                } label: {
                    Image(systemName: "doc.on.doc").foregroundStyle(GDColor.deepTeal)
                }
            }
            .padding(11)
            .background(page)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    private func refreshAll() async {
        await loadSecurity()
        await loadVendorStatus()
    }

    private func loadSecurity() async {
        guard let token = appState.token else { return }
        do {
            let status = try await TransactionSecurity.getStatus(token: token)
            securityMethod = status.authorizationMethod
            biometricEnabled = status.biometricEnabled
        } catch {
            message = error.localizedDescription
            showMessage = true
        }
    }

    private func choosePIN() async {
        guard let token = appState.token else { return }
        do {
            try await TransactionSecurity.selectPIN(token: token)
            securityMethod = "pin"
            message = "PIN authorization selected."
        } catch { message = error.localizedDescription }
        showMessage = true
    }

    private func enableFaceID() async {
        guard let token = appState.token else { return }
        busy = true
        defer { busy = false }
        do {
            try await TransactionSecurity.enroll(token: token)
            try await TransactionSecurity.selectBiometric(token: token)
            securityMethod = "biometric"
            biometricEnabled = true
            message = "Biometric transaction authorization enabled."
        } catch { message = error.localizedDescription }
        showMessage = true
    }

    private func disableFaceID() async {
        guard let token = appState.token else { return }
        do {
            try await TransactionSecurity.disableBiometric(token: token)
            try await TransactionSecurity.selectPIN(token: token)
            securityMethod = "pin"
            biometricEnabled = false
            message = "Biometric authorization disabled."
        } catch { message = error.localizedDescription }
        showMessage = true
    }

    private func loadVendorStatus() async {
        guard let token = appState.token else { return }
        do { vendorStatus = try await VendorApiClient.status(token: token).lowercased() }
        catch { message = error.localizedDescription; showMessage = true }
    }

    private func requestVendor() async {
        guard let token = appState.token else { return }
        do {
            let result = try await VendorApiClient.request(token: token)
            vendorStatus = result.status.lowercased()
            message = result.message
        } catch { message = error.localizedDescription }
        showMessage = true
    }

    private func loadCredentials() async {
        guard let token = appState.token else { return }
        do {
            let credentials = try await VendorApiClient.credentials(token: token)
            apiKey = credentials.key
            apiSecret = credentials.secret
            showCredentials = false
            message = "Vendor credentials loaded."
        } catch { message = error.localizedDescription }
        showMessage = true
    }

    private func uploadPhoto(_ item: PhotosPickerItem) async {
        guard let token = appState.token else { return }
        isUploading = true
        defer { isUploading = false }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                throw ProfileAPIError.message("Could not read selected image.")
            }
            let url = try await ProfileAPI.upload(data: data, token: token)
            appState.profileImageURL = url
            UserDefaults.standard.set(url, forKey: "profile_image")
            message = "Profile photo updated."
        } catch { message = error.localizedDescription }
        showMessage = true
    }

    private func openWeb(_ address: String) {
        guard let url = URL(string: address) else { return }
        UIApplication.shared.open(url)
    }
}
