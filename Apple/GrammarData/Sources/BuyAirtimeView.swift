import SwiftUI
import UIKit
import ContactsUI
import AudioToolbox

// MARK: - Buy Airtime

struct BuyAirtimeView: View {
    @EnvironmentObject private var appState: AppState
    @AppStorage("grammar_data_dark_mode") private var isDarkMode = false

    @State private var selectedNetwork = "MTN"
    @State private var phone = ""
    @State private var amount = ""
    @State private var transactionPIN = ""
    @State private var securityMethod = "pin"
    @State private var biometricEnabled = false
    @State private var checkingSecurity = false

    @State private var loading = false
    @State private var loadingRotation = 0.0
    @State private var errorMessage = ""
    @State private var requestBlocked = false

    @State private var showContacts = false
    @State private var showConfirmation = false
    @State private var showPINSheet = false
    @State private var showReceipt = false

    @State private var receiptStatus = "pending"
    @State private var receiptMessage = ""
    @State private var receiptReference = ""
    @State private var receiptNetwork = ""
    @State private var receiptPhone = ""
    @State private var receiptAmount = 0
    @State private var receiptDate = Date()

    private let networks = ["MTN", "Airtel", "Glo", "T2"]
    private let quickAmounts = [100, 200, 500, 1000]
    private let keypadRows = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]]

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

    private var secondaryColor: Color {
        GDColor.muted
    }

    private var normalizedNumber: String {
        normalizePhone(phone)
    }

    private var amountValue: Int? {
        Int(amount)
    }

    private var isPhoneValid: Bool {
        normalizedNumber.range(
            of: #"^0[789][01][0-9]{8}$"#,
            options: .regularExpression
        ) != nil
    }

    private var isAmountValid: Bool {
        guard let value = amountValue else { return false }
        return (50...50000).contains(value)
    }

    private var detectedNetwork: String? {
        detectNetwork(normalizedNumber)
    }

    // MARK: Body

    var body: some View {
        ZStack {
            pageColor.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 19) {
                    header
                    networkSection
                    phoneSection
                    amountSection
                    purchaseButton
                    securityNote
                }
                .padding(18)
                .padding(.bottom, 30)
            }

            if loading {
                loadingOverlay
            }
        }
        .navigationTitle("Buy Airtime")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(isDarkMode ? .dark : .light)
        .task {
            await loadSecurityStatus()
        }
        .sheet(isPresented: $showContacts) {
            AirtimeContactPicker { pickedNumber in
                phone = String(pickedNumber.filter { $0.isNumber || $0 == "+" }.prefix(14))
                if let detected = detectNetwork(normalizePhone(phone)) {
                    selectedNetwork = detected
                }
            }
        }
        .sheet(isPresented: $showConfirmation) {
            confirmationSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showPINSheet) {
            pinSheet
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .interactiveDismissDisabled(loading)
        }
        .sheet(isPresented: $showReceipt) {
            AirtimeReceiptView(
                status: receiptStatus,
                message: receiptMessage,
                reference: receiptReference,
                network: receiptNetwork,
                phone: receiptPhone,
                amount: receiptAmount,
                date: receiptDate,
                isDarkMode: isDarkMode,
                onDone: { showReceipt = false }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 11) {
                RoundedRectangle(cornerRadius: 14)
                    .fill(GDColor.deepTeal)
                    .frame(width: 48, height: 48)
                    .overlay {
                        Image(systemName: "phone.arrow.up.right.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(GDColor.warmAmber)
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Instant Airtime Top-up")
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(titleColor)
                    Text("Buy airtime directly from your wallet.")
                        .font(.system(size: 12))
                        .foregroundStyle(secondaryColor)
                }
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Network

    private var networkSection: some View {
        VStack(alignment: .leading, spacing: 11) {
            sectionTitle("SELECT NETWORK")

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 9),
                          GridItem(.flexible(), spacing: 9)],
                spacing: 9
            ) {
                ForEach(networks, id: \.self) { network in
                    networkButton(network)
                }
            }

            if let detectedNetwork, isPhoneValid {
                Text("Detected network: \(detectedNetwork). You can change it manually if necessary.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(GDColor.deepTeal)
            } else if !phone.isEmpty {
                Text(isPhoneValid
                     ? "Network not recognized. Please select manually."
                     : "Enter a complete Nigerian phone number.")
                    .font(.system(size: 11))
                    .foregroundStyle(secondaryColor)
            }
        }
    }

    private func networkButton(_ network: String) -> some View {
        let selected = selectedNetwork == network

        return Button {
            selectedNetwork = network
            UISelectionFeedbackGenerator().selectionChanged()
        } label: {
            HStack(spacing: 9) {
                NetworkLogoView(network: network)
                    .frame(width: 34, height: 34)

                Text(network == "T2" ? "T2 / 9mobile" : network)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(selected ? GDColor.warmAmber : titleColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 2)

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(GDColor.warmAmber)
                }
            }
            .padding(11)
            .background(selected ? GDColor.deepTeal : cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(selected ? GDColor.warmAmber : Color.clear, lineWidth: 1.5)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: Phone

    private var phoneSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("PHONE NUMBER")

            HStack(spacing: 9) {
                Image(systemName: "phone.fill")
                    .foregroundStyle(GDColor.deepTeal)

                TextField("08012345678", text: $phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .foregroundStyle(titleColor)
                    .onChange(of: phone) { newValue in
                        let cleaned = String(newValue.filter { $0.isNumber || $0 == "+" }.prefix(14))
                        if cleaned != newValue { phone = cleaned }
                        if let detected = detectNetwork(normalizePhone(cleaned)) {
                            selectedNetwork = detected
                        }
                    }

                Button {
                    showContacts = true
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: "person.crop.circle")
                            .font(.system(size: 20))
                        Text("Contacts")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(GDColor.deepTeal)
                }
                .padding(.leading, 7)
            }
            .padding(14)
            .background(cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 14))

            Text("Enter a number or select one from your contacts.")
                .font(.system(size: 11))
                .foregroundStyle(secondaryColor)
        }
    }

    // MARK: Amount

    private var amountSection: some View {
        VStack(alignment: .leading, spacing: 11) {
            sectionTitle("AIRTIME AMOUNT")

            HStack(spacing: 9) {
                Text("₦")
                    .font(.system(size: 21, weight: .heavy))
                    .foregroundStyle(GDColor.deepTeal)

                TextField("Enter amount", text: $amount)
                    .keyboardType(.numberPad)
                    .foregroundStyle(titleColor)
                    .onChange(of: amount) { newValue in
                        amount = String(newValue.filter(\.isNumber).prefix(5))
                    }
            }
            .padding(15)
            .background(cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 14))

            Text("Minimum ₦50 • Maximum ₦50,000 (whole naira only)")
                .font(.system(size: 11))
                .foregroundStyle(secondaryColor)

            HStack(spacing: 8) {
                ForEach(quickAmounts, id: \.self) { value in
                    Button {
                        amount = "\(value)"
                        UISelectionFeedbackGenerator().selectionChanged()
                    } label: {
                        Text("₦\(value)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(GDColor.deepTeal)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(cardColor)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: Purchase Button

    private var purchaseButton: some View {
        Button {
            showConfirmation = true
        } label: {
            HStack {
                Image(systemName: "bolt.fill")
                Text("CONTINUE")
                Spacer()
                if let amountValue {
                    Text("₦\(amountValue.formatted())")
                }
            }
            .font(.system(size: 14, weight: .heavy))
            .foregroundStyle(GDColor.warmAmber)
            .padding(17)
            .frame(maxWidth: .infinity)
            .background(GDColor.deepTeal)
            .clipShape(RoundedRectangle(cornerRadius: 15))
        }
        .buttonStyle(.plain)
        .disabled(loading || requestBlocked || !isPhoneValid || !isAmountValid)
        .opacity(loading || requestBlocked || !isPhoneValid || !isAmountValid ? 0.5 : 1)
    }

    private var securityNote: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "lock.shield.fill")
                .foregroundStyle(GDColor.warmAmber)
            Text("Your purchase is protected by GRAMMAR DATA transaction security. Confirm the phone number and amount before proceeding.")
                .font(.system(size: 11))
                .foregroundStyle(secondaryColor)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 13))
    }

    // MARK: Confirmation Sheet

    private var confirmationSheet: some View {
        NavigationStack {
            VStack(spacing: 17) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 39))
                    .foregroundStyle(GDColor.deepTeal)

                Text("Confirm Airtime Purchase")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(titleColor)

                summaryRow("Network", selectedNetwork)
                summaryRow("Phone Number", normalizedNumber)
                summaryRow("Amount", "₦\(amountValue ?? 0)")

                Text("The amount will be deducted from your GRAMMAR DATA wallet. Please confirm that these details are correct.")
                    .font(.system(size: 12))
                    .foregroundStyle(secondaryColor)
                    .multilineTextAlignment(.center)

                Button {
                    showConfirmation = false
                    transactionPIN = ""
                    showPINSheet = true
                } label: {
                    Text("CONTINUE TO AUTHORIZE")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(GDColor.warmAmber)
                        .frame(maxWidth: .infinity)
                        .padding(16)
                        .background(GDColor.deepTeal)
                        .clipShape(RoundedRectangle(cornerRadius: 13))
                }
                Spacer()
            }
            .padding(22)
            .background(pageColor.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { showConfirmation = false }
                }
            }
        }
    }

    private func summaryRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(secondaryColor)
            Spacer()
            Text(value).fontWeight(.bold).foregroundStyle(titleColor)
        }
        .font(.system(size: 13))
        .padding(.vertical, 4)
    }

    // MARK: PIN Sheet

    private var pinSheet: some View {
        NavigationStack {
            VStack(spacing: 17) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 35))
                    .foregroundStyle(GDColor.deepTeal)

                Text("Authorize Airtime Purchase")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(titleColor)

                if checkingSecurity {
                    ProgressView("Checking transaction security...")
                        .font(.system(size: 12))
                        .foregroundStyle(secondaryColor)
                } else if securityMethod == "biometric" && biometricEnabled {
                    Text("Face ID is selected for transaction authorization.")
                        .font(.system(size: 12))
                        .foregroundStyle(secondaryColor)
                        .multilineTextAlignment(.center)

                    Button {
                        Task { await purchaseAirtime(useBiometric: true) }
                    } label: {
                        Label("Authorize with Face ID", systemImage: "faceid")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(GDColor.warmAmber)
                            .frame(maxWidth: .infinity)
                            .padding(15)
                            .background(GDColor.deepTeal)
                            .clipShape(RoundedRectangle(cornerRadius: 13))
                    }
                    .disabled(loading)

                    Button("Use Transaction PIN instead") {
                        Task { await switchToPIN() }
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .disabled(loading)
                } else {
                    Text("Enter your 4-digit Transaction PIN.")
                        .font(.system(size: 12))
                        .foregroundStyle(secondaryColor)
                }

                if securityMethod != "biometric" || !biometricEnabled {
                HStack(spacing: 18) {
                    ForEach(0..<4, id: \.self) { index in
                        Circle()
                            .fill(index < transactionPIN.count ? GDColor.warmAmber : Color.gray.opacity(0.22))
                            .frame(width: 14, height: 14)
                            .overlay(Circle().stroke(GDColor.warmAmber.opacity(0.7), lineWidth: 1))
                    }
                }
                .padding(.vertical, 7)

                ForEach(keypadRows.indices, id: \.self) { row in
                    HStack(spacing: 24) {
                        ForEach(keypadRows[row], id: \.self) { digit in
                            pinDigit(digit)
                        }
                    }
                }

                HStack(spacing: 24) {
                    Color.clear.frame(width: 62, height: 54)
                    pinDigit("0")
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
                    .disabled(loading || transactionPIN.isEmpty)
                }

                Button {
                    Task { await purchaseAirtime(useBiometric: false) }
                } label: {
                    HStack {
                        if loading { ProgressView().tint(GDColor.warmAmber) }
                        Text("CONFIRM PAYMENT")
                    }
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(GDColor.warmAmber)
                    .frame(maxWidth: .infinity)
                    .padding(16)
                    .background(GDColor.deepTeal)
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                }
                .disabled(transactionPIN.count != 4 || loading)
                }

                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .font(.system(size: 12))
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                Spacer(minLength: 4)
            }
            .padding(22)
            .background(pageColor.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") {
                        guard !loading else { return }
                        transactionPIN = ""
                        showPINSheet = false
                    }
                    .disabled(loading)
                }
            }
        }
    }

    private func pinDigit(_ digit: String) -> some View {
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
        .buttonStyle(.plain)
        .disabled(loading || transactionPIN.count >= 4)
    }

    // MARK: Loading Overlay

    private var loadingOverlay: some View {
        ZStack {
            Color.black.opacity(0.58).ignoresSafeArea()

            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.18), lineWidth: 6)
                        .frame(width: 88, height: 88)
                    Circle()
                        .trim(from: 0.08, to: 0.78)
                        .stroke(
                            AngularGradient(
                                colors: [GDColor.warmAmber, .white, GDColor.warmAmber],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round)
                        )
                        .frame(width: 88, height: 88)
                        .rotationEffect(.degrees(loadingRotation))
                    Image(systemName: "phone.arrow.up.right.fill")
                        .font(.system(size: 27, weight: .bold))
                        .foregroundStyle(GDColor.warmAmber)
                }
                .onAppear {
                    withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
                        loadingRotation = 360
                    }
                }

                Text("GRAMMAR DATA")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(.white)
                Text("Processing your Airtime purchase...")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
                Text("Please do not close the app or submit again.")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
            }
            .padding(28)
            .frame(maxWidth: 290)
            .background(GDColor.deepTeal)
            .clipShape(RoundedRectangle(cornerRadius: 24))
        }
    }

    // MARK: Transaction Security Status

    @MainActor
    private func loadSecurityStatus() async {
        guard let token = appState.token, !token.isEmpty else { return }
        checkingSecurity = true
        defer { checkingSecurity = false }

        do {
            let status = try await TransactionSecurity.getStatus(token: token)
            securityMethod = status.authorizationMethod
            biometricEnabled = status.biometricEnabled && status.hasPublicKey
        } catch {
            // Keep PIN as the safe default if security status cannot be read.
            securityMethod = "pin"
            biometricEnabled = false
        }
    }

    @MainActor
    private func switchToPIN() async {
        guard let token = appState.token else { return }
        do {
            try await TransactionSecurity.selectPIN(token: token)
            securityMethod = "pin"
            transactionPIN = ""
            errorMessage = "Enter your 4-digit Transaction PIN."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: Purchase API

    @MainActor
    private func purchaseAirtime(useBiometric: Bool = false) async {
        guard !loading, !requestBlocked else { return }

        guard let token = appState.token, !token.isEmpty else {
            errorMessage = "Your session has expired. Please log in again."
            return
        }

        guard isPhoneValid, isAmountValid, let value = amountValue else {
            errorMessage = "Check the phone number and amount."
            return
        }

        if !useBiometric && transactionPIN.count != 4 { return }
        if useBiometric && !(securityMethod == "biometric" && biometricEnabled) {
            errorMessage = "Face ID transaction authorization is not enabled."
            return
        }

        loading = true
        errorMessage = ""
        defer { loading = false }

        let requestRef = "GDAT" + UUID().uuidString
            .replacingOccurrences(of: "-", with: "")
            .uppercased()

        let apiNetwork = selectedNetwork == "T2" ? "9mobile" : selectedNetwork

        var body: [String: Any]

        if useBiometric {
            do {
                body = try await TransactionSecurity.authorizeAirtimePurchase(
                    token: token,
                    network: selectedNetwork,
                    phone: normalizedNumber,
                    amount: value,
                    requestReference: requestRef
                )
                body["network"] = apiNetwork
                body["phone"] = normalizedNumber
                body["amount"] = value
                body["request_ref"] = requestRef
                body["platform"] = "ios"
            } catch {
                errorMessage = error.localizedDescription
                transactionPIN = ""
                return
            }
        } else {
            body = [
                "network": apiNetwork,
                "phone": normalizedNumber,
                "amount": value,
                "transaction_pin": transactionPIN,
                "request_ref": requestRef,
                "platform": "ios"
            ]
        }

        guard let url = URL(string: "https://api.grammardata.com.ng/buy_airtime.php") else {
            errorMessage = "Invalid purchase server address."
            return
        }

        do {
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 70
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)

            let (data, response) = try await URLSession.shared.data(for: request)

            guard let http = response as? HTTPURLResponse else {
                await showPendingReceipt(
                    reference: requestRef,
                    message: "We could not confirm the result. Check Transaction History before trying again. Do not resubmit."
                )
                return
            }

            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                await showPendingReceipt(
                    reference: requestRef,
                    message: "The server response could not be verified. Check Transaction History before trying again."
                )
                return
            }

            let status = (
                json["status"] as? String
                ?? ((json["success"] as? Bool == true) ? "pending" : "failed")
            ).lowercased()

            let message = json["message"] as? String
                ?? "The server returned HTTP \(http.statusCode)."

            let reference = json["reference"] as? String ?? requestRef

            if status == "successful" {
                await finishReceipt(
                    status: "successful",
                    message: message,
                    reference: reference,
                    network: selectedNetwork,
                    phone: normalizedNumber,
                    amount: value
                )
                try? await appState.refreshWallet()

            } else if status == "pending" || http.statusCode == 202 {
                await showPendingReceipt(
                    reference: reference,
                    message: "\(message)\n\nCheck Transaction History. Do not submit again."
                )
                try? await appState.refreshWallet()

            } else {
                await finishReceipt(
                    status: "failed",
                    message: message,
                    reference: reference,
                    network: selectedNetwork,
                    phone: normalizedNumber,
                    amount: value
                )
                try? await appState.refreshWallet()
            }

        } catch {
            await showPendingReceipt(
                reference: requestRef,
                message: "We could not confirm the final result. Check Transaction History before trying again. Do not resubmit."
            )
        }
    }

    @MainActor
    private func finishReceipt(
        status: String,
        message: String,
        reference: String,
        network: String,
        phone: String,
        amount: Int
    ) async {
        receiptStatus = status
        receiptMessage = message
        receiptReference = reference
        receiptNetwork = network
        receiptPhone = phone
        receiptAmount = amount
        receiptDate = Date()
        transactionPIN = ""
        showPINSheet = false
        showReceipt = true

        if status == "successful" {
            GrammarDataSound.playPurchaseFeedback(for: "successful")
        } else {
            GrammarDataSound.playPurchaseFeedback(for: "failed")
        }
    }

    @MainActor
    private func showPendingReceipt(reference: String, message: String) async {
        requestBlocked = true
        receiptStatus = "pending"
        receiptMessage = message
        receiptReference = reference
        receiptNetwork = selectedNetwork
        receiptPhone = normalizedNumber
        receiptAmount = amountValue ?? 0
        receiptDate = Date()
        transactionPIN = ""
        showPINSheet = false
        showReceipt = true
        GrammarDataSound.playPurchaseFeedback(for: "pending")
    }

    // MARK: Helpers

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .heavy))
            .tracking(0.8)
            .foregroundStyle(secondaryColor)
    }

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

    private func detectNetwork(_ number: String) -> String? {
        guard number.count == 11 else { return nil }

        let prefixes: [(String, String)] = [
            ("07025", "MTN"), ("07026", "MTN"),
            ("0802", "Airtel"), ("0803", "MTN"), ("0805", "Glo"),
            ("0806", "MTN"), ("0807", "Glo"), ("0808", "Airtel"),
            ("0809", "T2"), ("0810", "MTN"), ("0811", "Glo"),
            ("0812", "Airtel"), ("0813", "MTN"), ("0814", "MTN"),
            ("0815", "Glo"), ("0816", "MTN"), ("0817", "T2"),
            ("0818", "T2"), ("0701", "Airtel"), ("0703", "MTN"),
            ("0704", "MTN"), ("0705", "Glo"), ("0706", "MTN"),
            ("0707", "MTN"), ("0708", "Airtel"), ("0901", "Airtel"),
            ("0902", "Airtel"), ("0903", "MTN"), ("0904", "Airtel"),
            ("0905", "Glo"), ("0906", "MTN"), ("0907", "Airtel"),
            ("0908", "T2"), ("0909", "T2"), ("0911", "Airtel"),
            ("0912", "Airtel"), ("0913", "MTN"), ("0915", "Glo"),
            ("0916", "MTN")
        ]

        return prefixes.first { number.hasPrefix($0.0) }?.1
    }
}

// MARK: - Airtime Receipt

private struct AirtimeReceiptView: View {
    let status: String
    let message: String
    let reference: String
    let network: String
    let phone: String
    let amount: Int
    let date: Date
    let isDarkMode: Bool
    let onDone: () -> Void

    @State private var shareItems: [Any] = []
    @State private var showShare = false

    private var success: Bool { status.lowercased() == "successful" }
    private var failed: Bool { status.lowercased() == "failed" }
    private var statusTitle: String {
        success ? "Purchase Successful" : (failed ? "Purchase Failed" : "Purchase Pending")
    }
    private var statusColor: Color {
        success ? Color(red: 0.10, green: 0.68, blue: 0.42)
            : (failed ? Color(red: 0.82, green: 0.20, blue: 0.20) : GDColor.warmAmber)
    }
    private var page: Color { isDarkMode ? GDColor.darkPage : Color.white }
    private var ink: Color { isDarkMode ? .white : GDColor.ink }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 15) {
                    Image(systemName: success ? "checkmark.circle.fill" : (failed ? "xmark.circle.fill" : "clock.fill"))
                        .font(.system(size: 66))
                        .foregroundStyle(statusColor)

                    Text(statusTitle)
                        .font(.system(size: 21, weight: .heavy))
                        .foregroundStyle(statusColor)

                    Text("GRAMMAR DATA")
                        .font(.system(size: 12, weight: .heavy))
                        .tracking(3)
                        .foregroundStyle(GDColor.warmAmber)

                    Text("AIRTIME PURCHASE RECEIPT")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(GDColor.muted)

                    VStack(spacing: 12) {
                        receiptRow("Status", statusTitle)
                        Divider()
                        receiptRow("Network", network)
                        receiptRow("Phone Number", phone)
                        receiptRow("Amount", "₦\(amount.formatted())")
                        receiptRow("Reference", reference.isEmpty ? "—" : reference)
                        receiptRow("Date", date.formatted(date: .abbreviated, time: .shortened))
                    }
                    .padding(16)
                    .background(isDarkMode ? GDColor.darkCard : Color(red: 0.97, green: 0.98, blue: 0.98))
                    .clipShape(RoundedRectangle(cornerRadius: 17))

                    if !message.isEmpty {
                        Text(message)
                            .font(.system(size: 11))
                            .foregroundStyle(ink.opacity(0.8))
                            .multilineTextAlignment(.center)
                    }

                    HStack(spacing: 10) {
                        Button {
                            share(asPDF: false)
                        } label: {
                            Label("Share Image", systemImage: "photo")
                                .font(.system(size: 12, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .padding(13)
                                .background(GDColor.deepTeal)
                                .foregroundStyle(GDColor.warmAmber)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        Button {
                            share(asPDF: true)
                        } label: {
                            Label("Share PDF", systemImage: "doc.richtext")
                                .font(.system(size: 12, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .padding(13)
                                .background(GDColor.deepTeal)
                                .foregroundStyle(GDColor.warmAmber)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    Button("Done", action: onDone)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(GDColor.deepTeal)
                        .padding(.top, 3)
                }
                .padding(20)
            }
            .background(page.ignoresSafeArea())
            .navigationTitle("Transaction Receipt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close", action: onDone)
                }
            }
            .sheet(isPresented: $showShare) {
                AirtimeShareSheet(items: shareItems)
            }
        }
    }

    private func receiptRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(GDColor.muted)
            Spacer(minLength: 12)
            Text(value)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(ink)
                .multilineTextAlignment(.trailing)
                .textSelection(.enabled)
        }
    }

    private func share(asPDF: Bool) {
        let dateText = date.formatted(date: .abbreviated, time: .shortened)
        let rows = [
            ("Status", statusTitle),
            ("Network", network),
            ("Phone Number", phone),
            ("Amount", "₦\(amount.formatted())"),
            ("Reference", reference),
            ("Date", dateText),
            ("Message", message)
        ]

        if asPDF, let data = makePDF(rows: rows) {
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("GrammarData-Airtime-Receipt.pdf")
            do {
                try data.write(to: url, options: .atomic)
                shareItems = [url]
                showShare = true
            } catch { }
        } else if let image = makeImage(rows: rows) {
            shareItems = [image]
            showShare = true
        }
    }

    private func makeImage(rows: [(String, String)]) -> UIImage? {
        let size = CGSize(width: 900, height: 1050)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))

            let teal = UIColor(red: 0.09, green: 0.29, blue: 0.33, alpha: 1)
            let gold = UIColor(red: 0.95, green: 0.68, blue: 0.33, alpha: 1)
            let heading = "GRAMMAR DATA" as NSString
            heading.draw(at: CGPoint(x: 70, y: 70), withAttributes: [
                .font: UIFont.boldSystemFont(ofSize: 38), .foregroundColor: teal
            ])
            ("AIRTIME PURCHASE RECEIPT" as NSString).draw(at: CGPoint(x: 70, y: 125), withAttributes: [
                .font: UIFont.boldSystemFont(ofSize: 22), .foregroundColor: gold
            ])
            (statusTitle as NSString).draw(at: CGPoint(x: 70, y: 195), withAttributes: [
                .font: UIFont.boldSystemFont(ofSize: 32), .foregroundColor: success ? UIColor.systemGreen : (failed ? UIColor.systemRed : UIColor.systemOrange)
            ])

            var y: CGFloat = 290
            for (label, value) in rows {
                (label as NSString).draw(at: CGPoint(x: 70, y: y), withAttributes: [
                    .font: UIFont.systemFont(ofSize: 19, weight: .medium),
                    .foregroundColor: UIColor.gray
                ])
                (value as NSString).draw(
                    in: CGRect(x: 340, y: y, width: 490, height: 58),
                    withAttributes: [
                        .font: UIFont.systemFont(ofSize: 19, weight: .semibold),
                        .foregroundColor: UIColor.darkText,
                        .paragraphStyle: {
                            let p = NSMutableParagraphStyle()
                            p.alignment = .right
                            return p
                        }()
                    ]
                )
                y += 82
            }
            ("Thank you for using GRAMMAR DATA." as NSString).draw(at: CGPoint(x: 70, y: 930), withAttributes: [
                .font: UIFont.systemFont(ofSize: 18, weight: .semibold), .foregroundColor: teal
            ])
        }
    }

    private func makePDF(rows: [(String, String)]) -> Data? {
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)
        let renderer = UIGraphicsPDFRenderer(bounds: page)
        return renderer.pdfData { context in
            context.beginPage()
            let teal = UIColor(red: 0.09, green: 0.29, blue: 0.33, alpha: 1)
            let gold = UIColor(red: 0.95, green: 0.68, blue: 0.33, alpha: 1)

            ("GRAMMAR DATA" as NSString).draw(at: CGPoint(x: 45, y: 55), withAttributes: [
                .font: UIFont.boldSystemFont(ofSize: 27), .foregroundColor: teal
            ])
            ("AIRTIME PURCHASE RECEIPT" as NSString).draw(at: CGPoint(x: 45, y: 95), withAttributes: [
                .font: UIFont.boldSystemFont(ofSize: 15), .foregroundColor: gold
            ])
            (statusTitle as NSString).draw(at: CGPoint(x: 45, y: 145), withAttributes: [
                .font: UIFont.boldSystemFont(ofSize: 21),
                .foregroundColor: success ? UIColor.systemGreen : (failed ? UIColor.systemRed : UIColor.systemOrange)
            ])

            var y: CGFloat = 210
            for (label, value) in rows {
                (label as NSString).draw(at: CGPoint(x: 45, y: y), withAttributes: [
                    .font: UIFont.systemFont(ofSize: 11, weight: .medium),
                    .foregroundColor: UIColor.gray
                ])
                (value as NSString).draw(
                    in: CGRect(x: 190, y: y, width: 355, height: 42),
                    withAttributes: [
                        .font: UIFont.systemFont(ofSize: 11, weight: .semibold),
                        .foregroundColor: UIColor.darkText,
                        .paragraphStyle: {
                            let p = NSMutableParagraphStyle()
                            p.alignment = .right
                            return p
                        }()
                    ]
                )
                y += 58
            }
            ("Thank you for using GRAMMAR DATA." as NSString).draw(at: CGPoint(x: 45, y: 770), withAttributes: [
                .font: UIFont.systemFont(ofSize: 11, weight: .semibold), .foregroundColor: teal
            ])
        }
    }
}

// MARK: - Share Sheet

private struct AirtimeShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

// MARK: - Contacts Picker

private struct AirtimeContactPicker: UIViewControllerRepresentable {
    let onSelect: (String) -> Void

    func makeUIViewController(context: Context) -> CNContactPickerViewController {
        let picker = CNContactPickerViewController()
        picker.delegate = context.coordinator
        picker.displayedPropertyKeys = [CNContactPhoneNumbersKey]
        return picker
    }

    func updateUIViewController(_ controller: CNContactPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelect: onSelect)
    }

    final class Coordinator: NSObject, CNContactPickerDelegate {
        let onSelect: (String) -> Void

        init(onSelect: @escaping (String) -> Void) {
            self.onSelect = onSelect
        }

        func contactPicker(_ picker: CNContactPickerViewController, didSelect contactProperty: CNContactProperty) {
            guard let number = contactProperty.value as? CNPhoneNumber else { return }
            onSelect(number.stringValue)
        }
    }
}
