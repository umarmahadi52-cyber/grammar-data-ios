import SwiftUI
import UIKit
import ContactsUI
import LocalAuthentication

// MARK: - Buy Data View

struct BuyDataView: View {

    @EnvironmentObject private var appState: AppState

    @AppStorage("grammar_data_dark_mode")
    private var isDarkMode = false

    @State private var packages: [GDDataPackage] = []
    @State private var selectedNetwork = "MTN"
    @State private var selectedCategory = "HOT"
    @State private var selectedPackage: GDDataPackage?

    @State private var phone = ""
    @State private var detectedNetwork: String?

    @State private var loading = false
    @State private var purchasing = false
    @State private var errorMessage = ""
    @State private var purchaseMessage = ""

    @State private var securityMethod = "pin"
    @State private var biometricEnabled = false
    @State private var checkingSecurity = false

    @State private var showContacts = false
    @State private var showPurchaseDialog = false
    @State private var showReceipt = false

    @State private var transactionPIN = ""
    @State private var purchaseResult: GDDataPurchaseResult?
    @State private var receiptPackage: GDDataPackage?
    @State private var receiptPhone = ""
    @State private var receiptDate = Date()

    @State private var requestBlocked = false

    private let networks = ["MTN", "Airtel", "Glo", "T2"]

    private let categories = [
        "HOT", "Night", "Daily", "Weekly", "Month", "Yearly"
    ]

    private let columns = [
        GridItem(.flexible(), spacing: 9),
        GridItem(.flexible(), spacing: 9),
        GridItem(.flexible(), spacing: 9)
    ]

    // MARK: Theme

    private var pageColor: Color {
        isDarkMode ? GDColor.darkPage : GDColor.pageLight
    }

    private var cardColor: Color {
        isDarkMode ? GDColor.darkCard : GDColor.cardWhite
    }

    private var titleColor: Color {
        isDarkMode ? .white : GDColor.ink
    }

    private var mutedColor: Color {
        GDColor.muted
    }

    // MARK: Network Normalization

    private func normalizeNetwork(_ value: String) -> String {
        let key = value.uppercased()
            .filter { $0.isLetter || $0.isNumber }

        if key == "T2" || key.contains("9MOBILE") ||
            key == "T29MOBILE" {
            return "T2"
        }

        if key.contains("MTN") { return "MTN" }
        if key.contains("AIRTEL") { return "Airtel" }
        if key.contains("GLO") { return "Glo" }

        return value
    }

    private func apiNetwork(_ value: String) -> String {
        value == "T2" ? "9mobile" : value
    }

    // MARK: Phone Number

    private func normalizePhone(_ value: String) -> String {
        let digits = value.filter(\.isNumber)

        if digits.hasPrefix("234") && digits.count == 13 {
            return "0" + digits.dropFirst(3)
        }

        if digits.count == 10 {
            return "0" + digits
        }

        return digits
    }

    private func validPhone(_ value: String) -> Bool {
        let number = normalizePhone(value)

        return number.range(
            of: #"^0[789][01][0-9]{8}$"#,
            options: .regularExpression
        ) != nil
    }

    // MARK: Automatic Network Detection

    private func detectPhoneNetwork(_ value: String) -> String? {

        let number = normalizePhone(value)

        guard number.count == 11 else { return nil }

        let prefixes: [(String, String)] = [
            ("07025", "MTN"),
            ("07026", "MTN"),

            ("0802", "Airtel"),
            ("0803", "MTN"),
            ("0805", "Glo"),
            ("0806", "MTN"),
            ("0807", "Glo"),
            ("0808", "Airtel"),
            ("0809", "T2"),

            ("0810", "MTN"),
            ("0811", "Glo"),
            ("0812", "Airtel"),
            ("0813", "MTN"),
            ("0814", "MTN"),
            ("0815", "Glo"),
            ("0816", "MTN"),
            ("0817", "T2"),
            ("0818", "T2"),

            ("0701", "Airtel"),
            ("0703", "MTN"),
            ("0704", "MTN"),
            ("0705", "Glo"),
            ("0706", "MTN"),
            ("0707", "MTN"),
            ("0708", "Airtel"),

            ("0901", "Airtel"),
            ("0902", "Airtel"),
            ("0903", "MTN"),
            ("0904", "Airtel"),
            ("0905", "Glo"),
            ("0906", "MTN"),
            ("0907", "Airtel"),
            ("0908", "T2"),
            ("0909", "T2"),

            ("0911", "Airtel"),
            ("0912", "Airtel"),
            ("0913", "MTN"),
            ("0915", "Glo"),
            ("0916", "MTN")
        ]

        return prefixes.first {
            number.hasPrefix($0.0)
        }?.1
    }

    // MARK: Package Category

    private func categoryOf(_ item: GDDataPackage) -> String {

        let validity = item.validity.lowercased()
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "_", with: " ")

        let details = "\(item.packageName) \(item.dataSize)"
            .lowercased()
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "_", with: " ")

        let combined = "\(validity) \(details)"

        if combined.contains("hot") { return "HOT" }
        if combined.contains("night") { return "Night" }

        if combined.contains("daily") ||
            combined.range(
                of: #"\b(1|2)\s*(day|days)\b"#,
                options: .regularExpression
            ) != nil {
            return "Daily"
        }

        if combined.contains("weekly") ||
            combined.range(
                of: #"\b(7|14)\s*(day|days)\b"#,
                options: .regularExpression
            ) != nil {
            return "Weekly"
        }

        if combined.contains("month") ||
            combined.range(
                of: #"\b30\s*(day|days)\b"#,
                options: .regularExpression
            ) != nil {
            return "Month"
        }

        if combined.contains("year") ||
            combined.range(
                of: #"\b365\s*(day|days)\b"#,
                options: .regularExpression
            ) != nil {
            return "Yearly"
        }

        return "Other"
    }

    private var networkPackages: [GDDataPackage] {
        packages.filter {
            normalizeNetwork($0.network) == selectedNetwork
        }
    }

    private var filteredPackages: [GDDataPackage] {

        if selectedCategory == "HOT" {
            return networkPackages
        }

        return networkPackages.filter {
            categoryOf($0) == selectedCategory
        }
    }

    // MARK: Body

    var body: some View {

        ZStack {

            pageColor.ignoresSafeArea()

            ScrollView {

                VStack(alignment: .leading, spacing: 19) {

                    header

                    phoneSection

                    networkSection

                    categorySection

                    packageSection

                    selectedPlanSection

                }
                .padding(17)
                .padding(.bottom, 30)
            }

            if purchasing {
                loadingOverlay
            }
        }
        .navigationTitle("Buy Data")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(isDarkMode ? .dark : .light)

        .task {
            await loadPackages()
            await loadSecurityStatus()
        }

        .sheet(isPresented: $showContacts) {
            GDContactPicker { pickedNumber in
                phone = pickedNumber
                updateDetectedNetwork()
            }
        }

        .sheet(isPresented: $showPurchaseDialog) {
            purchaseSheet
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }

        .sheet(isPresented: $showReceipt) {
            receiptSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }

    }

    // MARK: Header

    private var header: some View {

        HStack(spacing: 12) {

            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(GDColor.deepTeal)
                    .frame(width: 49, height: 49)

                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(GDColor.warmAmber)
            }

            VStack(alignment: .leading, spacing: 4) {

                Text("Buy Data")
                    .font(.system(size: 23, weight: .heavy))
                    .foregroundStyle(titleColor)

                Text("Choose your data bundle")
                    .font(.system(size: 12))
                    .foregroundStyle(mutedColor)
            }

            Spacer()

            Button {
                Task {
                    await loadPackages()
                    await loadSecurityStatus()
                }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(GDColor.deepTeal)
                    .padding(11)
                    .background(cardColor)
                    .clipShape(Circle())
            }
            .disabled(loading)
        }
    }

    // MARK: Phone Section

    private var phoneSection: some View {

        VStack(alignment: .leading, spacing: 9) {

            Text("Phone Number")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(titleColor)

            HStack(spacing: 9) {

                HStack(spacing: 8) {

                    Image(systemName: "phone.fill")
                        .foregroundStyle(GDColor.deepTeal)

                    TextField(
                        "Enter phone number",
                        text: $phone
                    )
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .onChange(of: phone) { _, _ in
                        updateDetectedNetwork()
                    }
                }
                .padding(14)
                .background(cardColor)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                Button {
                    showContacts = true
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: "person.crop.circle")
                            .font(.system(size: 21))

                        Text("Contacts")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(GDColor.deepTeal)
                    .frame(width: 75, height: 59)
                    .background(cardColor)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }

            if !phone.isEmpty {

                HStack(spacing: 6) {

                    Image(
                        systemName: detectedNetwork == nil
                            ? "info.circle"
                            : "checkmark.circle.fill"
                    )

                    Text(
                        detectedNetwork == nil
                            ? (validPhone(phone)
                               ? "Network not recognized. Select manually."
                               : "Enter a complete Nigerian phone number.")
                            : "Detected network: \(detectedNetwork!)"
                    )
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(
                    detectedNetwork == nil
                        ? mutedColor
                        : GDColor.deepTeal
                )
            }
        }
    }

    private func updateDetectedNetwork() {

        let cleaned = String(
            phone.filter { $0.isNumber || $0 == "+" }.prefix(14)
        )

        if cleaned != phone {
            phone = cleaned
            return
        }

        let detected = detectPhoneNetwork(phone)

        detectedNetwork = detected

        if let detected {
            if selectedNetwork != detected {
                selectedNetwork = detected
                selectedPackage = nil
            }
        }
    }

    // MARK: Network Section

    private var networkSection: some View {

        VStack(alignment: .leading, spacing: 11) {

            Text("Select Network")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(titleColor)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 9),
                    GridItem(.flexible(), spacing: 9)
                ],
                spacing: 9
            ) {

                ForEach(networks, id: \.self) { network in
                    networkButton(network)
                }
            }
        }
    }

    private func networkButton(_ network: String) -> some View {

        let selected = selectedNetwork == network

        return Button {

            selectedNetwork = network
            selectedPackage = nil

        } label: {

            HStack(spacing: 9) {

                networkBadge(network)

                Text(network == "T2" ? "T2 / 9mobile" : network)
                    .font(.system(size: 14, weight: .bold))

                Spacer()

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                }
            }
            .foregroundStyle(
                selected ? GDColor.warmAmber : titleColor
            )
            .padding(14)
            .background(
                selected ? GDColor.deepTeal : cardColor
            )
            .clipShape(RoundedRectangle(cornerRadius: 13))
            .overlay {
                RoundedRectangle(cornerRadius: 13)
                    .stroke(
                        selected ? GDColor.warmAmber : Color.clear,
                        lineWidth: 1.5
                    )
            }
        }
        .buttonStyle(.plain)
    }

    private func networkBadge(_ network: String) -> some View {
        NetworkLogoView(network: network)
    }

    // MARK: Categories

    private var categorySection: some View {

        VStack(alignment: .leading, spacing: 10) {

            Text("Data Categories")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(titleColor)

            ScrollView(.horizontal, showsIndicators: false) {

                HStack(spacing: 8) {

                    ForEach(categories, id: \.self) { category in

                        Button {
                            selectedCategory = category
                            selectedPackage = nil
                        } label: {

                            Text(category)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(
                                    selectedCategory == category
                                        ? GDColor.warmAmber
                                        : titleColor
                                )
                                .padding(.horizontal, 15)
                                .padding(.vertical, 10)
                                .background(
                                    selectedCategory == category
                                        ? GDColor.deepTeal
                                        : cardColor
                                )
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: Packages

    private var packageSection: some View {

        VStack(alignment: .leading, spacing: 12) {

            HStack {

                VStack(alignment: .leading, spacing: 3) {

                    Text("\(selectedNetwork) Data Plans")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(titleColor)

                    Text("\(filteredPackages.count) plans available")
                        .font(.system(size: 11))
                        .foregroundStyle(mutedColor)
                }

                Spacer()

                if loading {
                    ProgressView()
                        .tint(GDColor.deepTeal)
                }
            }

            if loading && packages.isEmpty {

                ProgressView("Loading data plans...")
                    .frame(maxWidth: .infinity)
                    .padding(30)

            } else if !errorMessage.isEmpty && packages.isEmpty {

                errorView

            } else if filteredPackages.isEmpty {

                emptyView

            } else {

                LazyVGrid(columns: columns, spacing: 9) {

                    ForEach(filteredPackages) { item in
                        packageCard(item)
                    }
                }
            }
        }
    }

    // MARK: Package Card

    private func packageCard(_ item: GDDataPackage) -> some View {

        let selected = selectedPackage?.id == item.id

        return Button {

            selectedPackage = item

        } label: {

            VStack(alignment: .leading, spacing: 8) {

                Text(
                    item.dataSize.isEmpty
                        ? item.packageName
                        : item.dataSize
                )
                .font(.system(size: 15, weight: .heavy))
                .foregroundStyle(titleColor)
                .lineLimit(2)
                .minimumScaleFactor(0.75)

                Text(item.packageName)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(mutedColor)
                    .lineLimit(2)
                    .frame(minHeight: 23, alignment: .topLeading)

                Text("₦\(item.price)")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(
                        isDarkMode ? GDColor.warmAmber : GDColor.deepTeal
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                HStack(spacing: 3) {

                    Image(systemName: "clock")

                    Text(item.validity.isEmpty
                         ? "N/A"
                         : item.validity)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(mutedColor)

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(GDColor.warmAmber)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(
                selected
                    ? GDColor.deepTeal.opacity(0.15)
                    : cardColor
            )
            .overlay {
                RoundedRectangle(cornerRadius: 13)
                    .stroke(
                        selected ? GDColor.warmAmber : Color.clear,
                        lineWidth: 1.6
                    )
            }
            .clipShape(RoundedRectangle(cornerRadius: 13))
        }
        .buttonStyle(.plain)
    }

    // MARK: Empty / Error

    private var emptyView: some View {

        VStack(spacing: 9) {

            Image(systemName: "tray")
                .font(.system(size: 30))
                .foregroundStyle(mutedColor)

            Text("No packages available")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(titleColor)

            Text("No \(selectedCategory) plans were found for \(selectedNetwork).")
                .font(.system(size: 11))
                .foregroundStyle(mutedColor)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(25)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }

    private var errorView: some View {

        VStack(spacing: 10) {

            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 30))
                .foregroundStyle(GDColor.warmAmber)

            Text(errorMessage)
                .font(.system(size: 12))
                .foregroundStyle(titleColor)
                .multilineTextAlignment(.center)

            Button("Try Again") {
                Task { await loadPackages() }
            }
            .buttonStyle(.borderedProminent)
            .tint(GDColor.deepTeal)
        }
        .frame(maxWidth: .infinity)
        .padding(22)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }

    // MARK: Selected Plan

    @ViewBuilder
    private var selectedPlanSection: some View {

        if let item = selectedPackage {

            VStack(alignment: .leading, spacing: 12) {

                Text("Selected Data Plan")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(titleColor)

                HStack {

                    VStack(alignment: .leading, spacing: 5) {

                        Text(item.dataSize)
                            .font(.system(size: 20, weight: .heavy))
                            .foregroundStyle(titleColor)

                        Text(item.packageName)
                            .font(.system(size: 11))
                            .foregroundStyle(mutedColor)

                        Text("\(selectedNetwork) • \(item.validity)")
                            .font(.system(size: 11))
                            .foregroundStyle(mutedColor)
                    }

                    Spacer()

                    Text("₦\(item.price)")
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(GDColor.deepTeal)
                }

                Divider()

                HStack {

                    Text("Recipient")
                        .foregroundStyle(mutedColor)

                    Spacer()

                    Text(phone.isEmpty ? "Not entered" : normalizePhone(phone))
                        .foregroundStyle(titleColor)
                        .fontWeight(.bold)
                }
                .font(.system(size: 12))

                Button {

                    purchaseMessage = ""
                    transactionPIN = ""
                    showPurchaseDialog = true

                } label: {

                    HStack {

                        Image(systemName: "lock.fill")

                        Text("BUY DATA")

                        Spacer()

                        Text("₦\(item.price)")
                    }
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(GDColor.warmAmber)
                    .padding(16)
                    .background(GDColor.deepTeal)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .disabled(!validPhone(phone) || requestBlocked)
                .opacity(
                    !validPhone(phone) || requestBlocked ? 0.5 : 1
                )
            }
            .padding(15)
            .background(cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 17))
        }
    }

    // MARK: Security Status

    @MainActor
    private func loadSecurityStatus() async {

        guard let token = appState.token, !token.isEmpty else {
            return
        }

        checkingSecurity = true
        defer { checkingSecurity = false }

        do {

            let status = try await TransactionSecurity.getStatus(
                token: token
            )

            securityMethod = status.authorizationMethod
            biometricEnabled = status.biometricEnabled && status.hasPublicKey

        } catch {

            // PIN remains the default when security status cannot be read.
            securityMethod = "pin"
            biometricEnabled = false
        }
    }

    // MARK: Purchase Sheet

    private var purchaseSheet: some View {

        NavigationStack {

            VStack(spacing: 18) {

                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 37))
                    .foregroundStyle(GDColor.deepTeal)

                Text("Confirm Data Purchase")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(titleColor)

                if let item = selectedPackage {

                    Text("\(item.dataSize) • ₦\(item.price)")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(GDColor.deepTeal)

                    Text("To: \(normalizePhone(phone))")
                        .font(.system(size: 13))
                        .foregroundStyle(mutedColor)
                }

                if securityMethod == "biometric" && biometricEnabled {

                    Text("Face ID is selected for transaction authorization.")
                        .font(.system(size: 12))
                        .foregroundStyle(mutedColor)
                        .multilineTextAlignment(.center)

                    Button {

                        Task { await purchaseWithFaceID() }

                    } label: {

                        Label("Authorize with Face ID", systemImage: "faceid")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(GDColor.warmAmber)
                            .frame(maxWidth: .infinity)
                            .padding(15)
                            .background(GDColor.deepTeal)
                            .clipShape(RoundedRectangle(cornerRadius: 13))
                    }
                    .disabled(purchasing)

                    Button("Use Transaction PIN instead") {

                        Task { await switchToPIN() }
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .disabled(purchasing)

                } else {

                    pinEntryPad

                    Button {
                        Task { await purchaseWithPIN() }
                    } label: {
                        Text("CONFIRM & BUY DATA")
                            .font(.system(size: 14, weight: .heavy))
                            .foregroundStyle(GDColor.warmAmber)
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .background(GDColor.deepTeal)
                            .clipShape(RoundedRectangle(cornerRadius: 13))
                    }
                    .disabled(transactionPIN.count != 4 || purchasing)
                }

                if !purchaseMessage.isEmpty {

                    Text(purchaseMessage)
                        .font(.system(size: 12))
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                Spacer()
            }
            .padding(22)
            .background(pageColor.ignoresSafeArea())
            .toolbar {

                ToolbarItem(placement: .topBarTrailing) {

                    Button("Close") {
                        showPurchaseDialog = false
                    }
                    .disabled(purchasing)
                }
            }
        }
    }

    // MARK: Four-Digit PIN Keypad

    private var pinEntryPad: some View {
        VStack(spacing: 12) {
            HStack(spacing: 17) {
                ForEach(0..<4, id: \.self) { index in
                    Circle()
                        .fill(index < transactionPIN.count ? GDColor.warmAmber : Color.gray.opacity(0.25))
                        .frame(width: 13, height: 13)
                        .overlay(Circle().stroke(GDColor.warmAmber.opacity(0.65), lineWidth: 1))
                }
            }
            .padding(.vertical, 8)

            let rows = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]]
            ForEach(rows.indices, id: \.self) { row in
                HStack(spacing: 22) {
                    ForEach(rows[row], id: \.self) { digit in
                        pinDigitButton(digit)
                    }
                }
            }

            HStack(spacing: 22) {
                if biometricEnabled {
                    Button {
                        Task { await purchaseWithFaceID() }
                    } label: {
                        Image(systemName: "faceid")
                            .font(.system(size: 23, weight: .semibold))
                            .foregroundStyle(GDColor.warmAmber)
                            .frame(width: 62, height: 54)
                            .background(GDColor.deepTeal)
                            .clipShape(Circle())
                    }
                    .disabled(purchasing)
                } else {
                    Color.clear.frame(width: 62, height: 54)
                }

                pinDigitButton("0")

                Button {
                    guard !transactionPIN.isEmpty else { return }
                    transactionPIN.removeLast()
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Image(systemName: "delete.left")
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(titleColor)
                        .frame(width: 62, height: 54)
                        .background(cardColor)
                        .clipShape(Circle())
                }
                .disabled(purchasing || transactionPIN.isEmpty)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func pinDigitButton(_ digit: String) -> some View {
        Button {
            guard transactionPIN.count < 4 else { return }
            transactionPIN.append(digit)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Text(digit)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(titleColor)
                .frame(width: 62, height: 54)
                .background(cardColor)
                .clipShape(Circle())
        }
        .disabled(purchasing || transactionPIN.count >= 4)
    }

    // MARK: Switch to PIN

    @MainActor
    private func switchToPIN() async {

        guard let token = appState.token else { return }

        do {

            try await TransactionSecurity.selectPIN(token: token)

            securityMethod = "pin"
            biometricEnabled = true
            transactionPIN = ""
            purchaseMessage = "Enter your 4-digit Transaction PIN."

        } catch {

            purchaseMessage = error.localizedDescription
        }
    }

    // MARK: PIN Purchase

    @MainActor
    private func purchaseWithPIN() async {

        guard transactionPIN.count == 4 else {
            purchaseMessage = "Enter your 4-digit Transaction PIN."
            return
        }

        guard let item = selectedPackage else { return }

        let body: [String: Any] = [
            "package_id": item.id,
            "phone": normalizePhone(phone),
            "transaction_pin": transactionPIN,
            "request_ref": makeRequestReference(),
            "platform": "ios"
        ]

        await submitPurchase(body: body, item: item)
    }

    // MARK: Face ID Purchase

    @MainActor
    private func purchaseWithFaceID() async {

        guard let token = appState.token,
              let item = selectedPackage else {
            return
        }

        purchasing = true
        purchaseMessage = ""

        defer { purchasing = false }

        do {

            let requestReference = makeRequestReference()

            var body = try await TransactionSecurity.authorizeDataPurchase(
                token: token,
                packageID: item.id,
                phone: normalizePhone(phone),
                requestReference: requestReference
            )

            body["package_id"] = item.id
            body["phone"] = normalizePhone(phone)
            body["request_ref"] = requestReference
            body["platform"] = "ios"

            await submitPurchase(body: body, item: item)

        } catch {

            purchaseMessage = error.localizedDescription
        }
    }

    // MARK: Reference

    private func makeRequestReference() -> String {
        "GD" + UUID().uuidString
            .replacingOccurrences(of: "-", with: "")
            .uppercased()
    }

    // MARK: Submit Purchase

    @MainActor
    private func submitPurchase(
        body: [String: Any],
        item: GDDataPackage
    ) async {

        guard let token = appState.token, !token.isEmpty else {
            purchaseMessage = "Please log in again."
            return
        }

        guard let url = URL(
            string: "https://api.grammardata.com.ng/buy_data.php"
        ) else {
            purchaseMessage = "Invalid purchase server address."
            return
        }

        purchasing = true
        purchaseMessage = ""

        defer { purchasing = false }

        do {

            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 60

            request.setValue(
                "application/json",
                forHTTPHeaderField: "Accept"
            )

            request.setValue(
                "application/json; charset=utf-8",
                forHTTPHeaderField: "Content-Type"
            )

            request.setValue(
                "Bearer \(token)",
                forHTTPHeaderField: "Authorization"
            )

            request.httpBody = try JSONSerialization.data(
                withJSONObject: body
            )

            let (data, response) = try await URLSession.shared.data(
                for: request
            )

            guard let http = response as? HTTPURLResponse else {
                requestBlocked = true
                receiptPackage = item
                receiptPhone = normalizePhone(phone)
                receiptDate = Date()
                purchaseResult = GDDataPurchaseResult(
                    status: "pending",
                    message: "We could not confirm the result. Check Transaction History before trying again. Do not resubmit.",
                    reference: body["request_ref"] as? String ?? ""
                )
                playPurchaseFeedback(for: "pending")
                showPurchaseDialog = false
                presentReceiptAfterClosingPurchaseSheet()
                return
            }

            let json = try JSONSerialization.jsonObject(
                with: data
            ) as? [String: Any] ?? [:]

            let status = (
                json["status"] as? String
                ?? ((json["success"] as? Bool == true) ? "pending" : "failed")
            ).lowercased()

            let message = json["message"] as? String
                ?? "The server did not return a transaction message."

            let reference = json["reference"] as? String
                ?? body["request_ref"] as? String
                ?? ""

            receiptPackage = item
            receiptPhone = normalizePhone(phone)
            receiptDate = Date()

            if status == "successful" {
                purchaseResult = GDDataPurchaseResult(
                    status: "successful",
                    message: message,
                    reference: reference
                )
                playPurchaseFeedback(for: "successful")
                showPurchaseDialog = false
                presentReceiptAfterClosingPurchaseSheet()
                try? await appState.refreshWallet()

            } else if status == "pending" || http.statusCode == 202 {
                requestBlocked = true
                purchaseResult = GDDataPurchaseResult(
                    status: "pending",
                    message: "Your request is processing. Check Transaction History. Do not submit again.",
                    reference: reference
                )
                playPurchaseFeedback(for: "pending")
                showPurchaseDialog = false
                presentReceiptAfterClosingPurchaseSheet()

            } else {
                purchaseResult = GDDataPurchaseResult(
                    status: "failed",
                    message: message,
                    reference: reference
                )
                playPurchaseFeedback(for: "failed")
                showPurchaseDialog = false
                presentReceiptAfterClosingPurchaseSheet()
                try? await appState.refreshWallet()
            }

        } catch {

            // A lost connection does not prove that the server rejected the purchase.
            // Keep the request blocked and show a Pending receipt; never auto-resubmit.
            requestBlocked = true
            receiptPackage = item
            receiptPhone = normalizePhone(phone)
            receiptDate = Date()
            purchaseResult = GDDataPurchaseResult(
                status: "pending",
                message: "We could not confirm the final result. Check Transaction History before trying again. Do not resubmit.",
                reference: body["request_ref"] as? String ?? ""
            )
            playPurchaseFeedback(for: "pending")
            showPurchaseDialog = false
            presentReceiptAfterClosingPurchaseSheet()
        }
    }

    // MARK: Transaction Feedback and Receipt Presentation

    @MainActor
    private func presentReceiptAfterClosingPurchaseSheet() {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 500_000_000)
            showReceipt = true
        }
    }

    private func playPurchaseFeedback(for status: String) {
        GrammarDataSound.playPurchaseFeedback(for: status)
    }

    private var normalizedReceiptStatus: String {
        (purchaseResult?.status ?? "pending").lowercased()
    }

    private var receiptStatusTitle: String {
        switch normalizedReceiptStatus {
        case "successful": return "Purchase Successful"
        case "failed": return "Purchase Failed"
        default: return "Purchase Pending"
        }
    }

    private var receiptStatusColor: Color {
        switch normalizedReceiptStatus {
        case "successful": return Color(red: 0.10, green: 0.68, blue: 0.42)
        case "failed": return Color(red: 0.82, green: 0.20, blue: 0.20)
        default: return Color(red: 0.88, green: 0.58, blue: 0.12)
        }
    }

    private var receiptStatusSymbol: String {
        switch normalizedReceiptStatus {
        case "successful": return "checkmark"
        case "failed": return "xmark"
        default: return "clock"
        }
    }

    // MARK: Loading Overlay

    private var loadingOverlay: some View {

        ZStack {
            Color.black.opacity(0.58).ignoresSafeArea()

            VStack(spacing: 17) {
                RotatingGrammarLoader()

                Text("Processing your request...")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(.white)

                Text("Please do not close the app or submit again.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.78))
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 30)
            .padding(.vertical, 28)
            .frame(maxWidth: 290)
            .background(GDColor.deepTeal)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: .black.opacity(0.25), radius: 20, y: 10)
        }
        .transition(.opacity)
    }

    // MARK: Receipt

    private var receiptSheet: some View {
        DataReceiptView(
            result: purchaseResult,
            package: receiptPackage,
            phone: receiptPhone,
            date: receiptDate,
            isDarkMode: isDarkMode,
            onDone: {
                showReceipt = false
                if normalizedReceiptStatus == "successful" {
                    selectedPackage = nil
                    transactionPIN = ""
                }
            },
            onClose: { showReceipt = false }
        )
    }

    // MARK: Load Packages

    @MainActor
    private func loadPackages() async {
        guard !loading else { return }
        guard let token = appState.token, !token.isEmpty else {
            errorMessage = "Please log in again. Your session is missing."
            return
        }
        loading = true
        errorMessage = ""
        defer { loading = false }
        do {
            packages = try await BuyDataApi.loadPackages(token: token)
            if packages.isEmpty {
                errorMessage = "No active data packages were returned."
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Branded Loading Ring

private struct RotatingGrammarLoader: View {
    @State private var rotation = 0.0

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.18), lineWidth: 5)
                .frame(width: 86, height: 86)

            Circle()
                .trim(from: 0.08, to: 0.78)
                .stroke(
                    AngularGradient(
                        colors: [GDColor.warmAmber, Color.white, GDColor.warmAmber],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                )
                .frame(width: 86, height: 86)
                .rotationEffect(.degrees(rotation))

            Image(systemName: "antenna.radiowaves.left.and.right")
                .font(.system(size: 29, weight: .bold))
                .foregroundStyle(GDColor.warmAmber)
        }
        .onAppear {
            withAnimation(.linear(duration: 1.25).repeatForever(autoreverses: false)) {
                rotation = 360
            }
        }
    }
}

// MARK: - Native Share Sheet

private struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) { }
}

// MARK: - Contacts Picker

private struct GDContactPicker: UIViewControllerRepresentable {

    let onSelect: (String) -> Void

    func makeUIViewController(
        context: Context
    ) -> CNContactPickerViewController {

        let picker = CNContactPickerViewController()
        picker.delegate = context.coordinator
        picker.displayedPropertyKeys = [
            CNContactPhoneNumbersKey
        ]

        return picker
    }

    func updateUIViewController(
        _ uiViewController: CNContactPickerViewController,
        context: Context
    ) { }

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelect: onSelect)
    }

    final class Coordinator: NSObject, CNContactPickerDelegate {

        let onSelect: (String) -> Void

        init(onSelect: @escaping (String) -> Void) {
            self.onSelect = onSelect
        }

        func contactPicker(
            _ picker: CNContactPickerViewController,
            didSelect contactProperty: CNContactProperty
        ) {

            guard let number = contactProperty.value as? CNPhoneNumber else {
                return
            }

            onSelect(number.stringValue)
        }
    }
}
