import SwiftUI
import PhotosUI
import UIKit

struct ProfileView: View {
    @EnvironmentObject private var appState: AppState
    @AppStorage("grammar_data_dark_mode") private var isDarkMode = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var isUploading = false
    @State private var loading = false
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

    private var page: Color { isDarkMode ? GDColor.darkPage : GDColor.pageLight }
    private var card: Color { isDarkMode ? GDColor.darkCard : GDColor.cardWhite }
    private var ink: Color { isDarkMode ? .white : GDColor.ink }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    profileHeader
                    personalInfo
                    transactionSecurity
                    vendorSection
                    accountSettings
                    Button(role: .destructive) { showLogout = true } label: {
                        Label("Log Out", systemImage: "rectangle.portrait.and.arrow.right")
                            .frame(maxWidth: .infinity).padding(15)
                    }
                    .background(card).clipShape(RoundedRectangle(cornerRadius: 15))
                    Button(role: .destructive) { showDelete = true } label: {
                        Label("Delete Account Permanently", systemImage: "trash")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(maxWidth: .infinity).padding(12)
                    }
                    .padding(.bottom, 20)
                }
                .padding(16)
            }
            .background(page.ignoresSafeArea())
            .navigationTitle("Profile")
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
        VStack(spacing: 10) {
            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                ZStack(alignment: .bottomTrailing) {
                    AsyncImage(url: URL(string: appState.profileImageURL)) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        Circle().fill(GDColor.warmAmber.opacity(0.22))
                            .overlay(Text(String(appState.userName.prefix(1)).uppercased())
                                .font(.system(size: 34, weight: .bold)).foregroundStyle(GDColor.deepTeal))
                    }
                    .frame(width: 92, height: 92).clipShape(Circle())
                    Circle().fill(GDColor.deepTeal).frame(width: 29, height: 29)
                        .overlay(Image(systemName: "camera.fill").font(.system(size: 12)).foregroundStyle(.white))
                }
            }
            if isUploading { ProgressView("Uploading photo…") }
            Text(appState.userName).font(.system(size: 20, weight: .bold)).foregroundStyle(ink)
            Text("GRAMMAR DATA MEMBER").font(.system(size: 10, weight: .heavy)).tracking(1.2)
                .foregroundStyle(GDColor.warmAmber)
            Text("Tap your photo to update it").font(.system(size: 11)).foregroundStyle(GDColor.muted)
        }
        .frame(maxWidth: .infinity).padding(18).background(card)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var personalInfo: some View {
        sectionCard("Personal Information", icon: "person.text.rectangle") {
            infoRow("Full Name", appState.userName)
            infoRow("Phone Number", appState.userPhone)
            infoRow("Email Address", appState.userEmail.isEmpty ? "Not provided" : appState.userEmail)
        }
    }

    private var transactionSecurity: some View {
        sectionCard("Transaction Security", icon: "lock.shield") {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Current method").font(.system(size: 12)).foregroundStyle(GDColor.muted)
                    Text(securityMethod == "biometric" && biometricEnabled ? "Face ID / Biometric" : "4-digit PIN")
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(ink)
                }
                Spacer()
                Button { Task { await loadSecurity() } } label: {
                    Image(systemName: "arrow.clockwise").foregroundStyle(GDColor.deepTeal)
                }
            }
            Divider()
            Button { Task { await choosePIN() } } label: {
                Label("Use 4-digit PIN", systemImage: "number").foregroundStyle(ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { Task { await enableFaceID() } } label: {
                Label("Enable Face ID / Biometric", systemImage: "faceid").foregroundStyle(ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { Task { await disableFaceID() } } label: {
                Label("Disable Biometric", systemImage: "hand.raised.slash").foregroundStyle(.red)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { showChangePIN = true } label: {
                Label("Change Transaction PIN", systemImage: "key.horizontal").foregroundStyle(ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var vendorSection: some View {
        sectionCard("Vendor Program", icon: "server.rack") {
            HStack {
                Text("Vendor status").foregroundStyle(GDColor.muted)
                Spacer()
                Text(vendorStatus.capitalized).font(.system(size: 12, weight: .bold))
                    .foregroundStyle(vendorStatus == "vendor" ? .green : GDColor.warmAmber)
            }
            if vendorStatus == "vendor" {
                Button { Task { await loadCredentials() } } label: {
                    Label("Load API Credentials", systemImage: "arrow.clockwise")
                }
                if !apiKey.isEmpty {
                    credentialRow("API Key", value: apiKey)
                    credentialRow("API Secret", value: apiSecret)
                    Toggle("Show credentials", isOn: $showCredentials)
                        .tint(GDColor.deepTeal)
                    if !showCredentials {
                        Text("Credentials are hidden. Keep them private and never place them in a mobile app or browser code.")
                            .font(.system(size: 11)).foregroundStyle(GDColor.muted)
                    }
                }
                Button { showDocs = true } label: {
                    Label("API URLs & Documentation", systemImage: "doc.text")
                }
            } else if vendorStatus == "pending" {
                Text("Your Vendor request is awaiting Admin approval.")
                    .font(.system(size: 12)).foregroundStyle(GDColor.muted)
            } else if vendorStatus == "revoked" || vendorStatus == "rejected" {
                Text("Your Vendor request is \(vendorStatus). Contact support for more information.")
                    .font(.system(size: 12)).foregroundStyle(GDColor.muted)
            } else {
                Text("Become a GRAMMAR DATA Vendor.")
                    .font(.system(size: 12)).foregroundStyle(GDColor.muted)
                Button { Task { await requestVendor() } } label: {
                    Label("Become a Vendor", systemImage: "person.badge.plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).tint(GDColor.deepTeal)
            }
            Button { Task { await loadVendorStatus() } } label: {
                Label("Refresh Vendor Status", systemImage: "arrow.clockwise")
            }
        }
    }

    private var accountSettings: some View {
        sectionCard("Account Settings", icon: "gearshape") {
            settingsButton("Change Password", icon: "lock") { showChangePassword = true }
            settingsButton("Notifications", icon: "bell") {
                message = "Notification preferences will be connected when iOS push notifications are enabled."
                showMessage = true
            }
            settingsButton("Terms of Service", icon: "doc.text") {
                openWeb("https://grammardata.com.ng/terms")
            }
            settingsButton("Privacy Policy", icon: "hand.raised") {
                openWeb("https://grammardata.com.ng/privacy")
            }
            settingsButton("Check for Updates", icon: "arrow.down.circle") {
                openWeb("https://apps.apple.com/")
            }
        }
    }

    private func sectionCard<Content: View>(_ title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            Label(title, systemImage: icon).font(.system(size: 15, weight: .bold)).foregroundStyle(ink)
            content()
        }.padding(15).frame(maxWidth: .infinity, alignment: .leading)
            .background(card).clipShape(RoundedRectangle(cornerRadius: 17))
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(title).font(.system(size: 12)).foregroundStyle(GDColor.muted)
            Spacer()
            Text(value).font(.system(size: 13, weight: .semibold)).foregroundStyle(ink).multilineTextAlignment(.trailing)
        }
    }

    private func settingsButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Label(title, systemImage: icon).foregroundStyle(ink)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundStyle(GDColor.muted)
            }.font(.system(size: 13))
        }
    }

    private func credentialRow(_ title: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(ink)
            Spacer()
            Text(showCredentials ? value : String(repeating: "•", count: min(value.count, 18)))
                .font(.system(size: 11, design: .monospaced)).foregroundStyle(ink).textSelection(.enabled)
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
        } catch { message = error.localizedDescription; showMessage = true }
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
        do {
            try await TransactionSecurity.enroll(token: token)
            try await TransactionSecurity.selectBiometric(token: token)
            securityMethod = "biometric"; biometricEnabled = true
            message = "Biometric transaction authorization enabled."
        } catch { message = error.localizedDescription }
        busy = false; showMessage = true
    }

    private func disableFaceID() async {
        guard let token = appState.token else { return }
        do {
            try await TransactionSecurity.disableBiometric(token: token)
            try await TransactionSecurity.selectPIN(token: token)
            securityMethod = "pin"; biometricEnabled = false
            message = "Biometric authorization disabled."
        } catch { message = error.localizedDescription }
        showMessage = true
    }

    private func loadVendorStatus() async {
        guard let token = appState.token else { return }
        do { vendorStatus = try await VendorApiClient.status(token: token) }
        catch { message = error.localizedDescription; showMessage = true }
    }

    private func requestVendor() async {
        guard let token = appState.token else { return }
        do {
            let result = try await VendorApiClient.request(token: token)
            vendorStatus = result.status; message = result.message
        } catch { message = error.localizedDescription }
        showMessage = true
    }

    private func loadCredentials() async {
        guard let token = appState.token else { return }
        do {
            let credentials = try await VendorApiClient.credentials(token: token)
            apiKey = credentials.key; apiSecret = credentials.secret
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
