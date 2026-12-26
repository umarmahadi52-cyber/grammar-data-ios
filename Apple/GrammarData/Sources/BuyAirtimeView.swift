import SwiftUI
import Foundation

// MARK: - Buy Airtime View

struct BuyAirtimeView: View {

    @EnvironmentObject private var appState: AppState

    @AppStorage("grammar_data_dark_mode")
    private var isDarkMode = false

    @State private var selectedNetwork = "MTN"
    @State private var phone = ""
    @State private var amount = ""
    @State private var transactionPIN = ""

    @State private var loading = false
    @State private var showResult = false
    @State private var resultTitle = ""
    @State private var resultMessage = ""
    @State private var resultReference = ""
    @State private var requestBlocked = false

    private let networks = ["MTN", "Airtel", "Glo", "9mobile"]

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

    // MARK: Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 21) {

                header

                networkSection

                phoneSection

                amountSection

                pinSection

                purchaseButton

                securityNote
            }
            .padding(18)
        }
        .background(pageColor.ignoresSafeArea())
        .navigationTitle("Buy Airtime")
        .navigationBarTitleDisplayMode(.inline)
        .alert(resultTitle, isPresented: $showResult) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(resultMessage)
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Buy Airtime")
                .font(.system(size: 26, weight: .heavy))
                .foregroundStyle(titleColor)

            Text("Recharge any Nigerian mobile number instantly.")
                .font(.system(size: 13))
                .foregroundStyle(GDColor.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Network Section

    private var networkSection: some View {
        VStack(alignment: .leading, spacing: 12) {

            sectionTitle("SELECT NETWORK")

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ],
                spacing: 10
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
        } label: {
            HStack(spacing: 8) {
                Image(systemName: networkIcon(network))
                    .font(.system(size: 17, weight: .bold))

                Text(network)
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
        }
        .buttonStyle(.plain)
    }

    // MARK: Phone Section

    private var phoneSection: some View {
        VStack(alignment: .leading, spacing: 10) {

            sectionTitle("PHONE NUMBER")

            HStack(spacing: 10) {
                Image(systemName: "phone.fill")
                    .foregroundStyle(GDColor.deepTeal)

                TextField("08012345678", text: $phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .foregroundStyle(titleColor)
            }
            .padding(15)
            .background(cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 13))

            Text("Enter the number you want to recharge.")
                .font(.system(size: 11))
                .foregroundStyle(GDColor.muted)
        }
    }

    // MARK: Amount Section

    private var amountSection: some View {
        VStack(alignment: .leading, spacing: 10) {

            sectionTitle("AIRTIME AMOUNT")

            HStack(spacing: 10) {
                Text("₦")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(GDColor.deepTeal)

                TextField("Enter amount", text: $amount)
                    .keyboardType(.decimalPad)
                    .foregroundStyle(titleColor)
            }
            .padding(15)
            .background(cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 13))

            Text("Minimum ₦50 — Maximum ₦50,000 (whole naira only)")
                .font(.system(size: 11))
                .foregroundStyle(GDColor.muted)

            // Quick Amount Buttons

            HStack(spacing: 8) {
                ForEach([100, 200, 500, 1000], id: \.self) { value in
                    Button {
                        amount = "\(value)"
                    } label: {
                        Text("₦\(value)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(GDColor.deepTeal)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(cardColor)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: Transaction PIN

    private var pinSection: some View {
        VStack(alignment: .leading, spacing: 10) {

            sectionTitle("TRANSACTION PIN")

            SecureField("Enter your transaction PIN", text: $transactionPIN)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .onChange(of: transactionPIN) { value in
                    transactionPIN = String(
                        value.filter(\.isNumber).prefix(4)
                    )
                }
                .padding(15)
                .background(cardColor)
                .clipShape(RoundedRectangle(cornerRadius: 13))
                .foregroundStyle(titleColor)
        }
    }

    // MARK: Purchase Button

    private var purchaseButton: some View {
        Button {
            Task {
                await purchaseAirtime()
            }
        } label: {
            HStack(spacing: 9) {
                if loading {
                    ProgressView()
                        .tint(GDColor.deepTeal)
                } else {
                    Image(systemName: "bolt.fill")
                }

                Text(loading ? "Processing..." : "Continue")
                    .font(.system(size: 15, weight: .heavy))
            }
            .foregroundStyle(GDColor.deepTeal)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(GDColor.warmAmber)
            .clipShape(RoundedRectangle(cornerRadius: 15))
        }
        .disabled(loading || requestBlocked)
        .opacity(loading || requestBlocked ? 0.6 : 1)
    }

    // MARK: Security Note

    private var securityNote: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "lock.shield.fill")
                .foregroundStyle(GDColor.warmAmber)

            Text("Your transaction is protected by GRAMMAR DATA transaction security. Always confirm the phone number and amount before proceeding.")
                .font(.system(size: 11))
                .foregroundStyle(GDColor.muted)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: Section Title

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .heavy))
            .tracking(0.8)
            .foregroundStyle(GDColor.muted)
    }

    // MARK: Network Icon

    private func networkIcon(_ network: String) -> String {
        switch network.lowercased() {
        case "mtn":
            return "antenna.radiowaves.left.and.right"
        case "airtel":
            return "antenna.radiowaves.left.and.right"
        case "glo":
            return "globe"
        default:
            return "simcard"
        }
    }

    // MARK: Phone Normalization

    private func normalizedPhone(_ value: String) -> String {
        let digits = value.filter { $0.isNumber }

        if digits.hasPrefix("234") && digits.count == 13 {
            return "0" + digits.dropFirst(3)
        }

        if digits.count == 10 {
            return "0" + digits
        }

        return digits
    }

    // MARK: Purchase Airtime

    @MainActor
    private func purchaseAirtime() async {

        guard !loading else { return }

        guard !requestBlocked else {
            showMessage(
                "Request needs checking",
                "Please check your transaction history before making another request."
            )
            return
        }

        guard let token = appState.token, !token.isEmpty else {
            showMessage(
                "Session expired",
                "Please log in again."
            )
            return
        }

        let cleanPhone = normalizedPhone(phone)

        guard cleanPhone.range(
            of: #"^0(?:70|80|81|90|91)[0-9]{8}$"#,
            options: .regularExpression
        ) != nil else {
            showMessage(
                "Invalid phone number",
                "Please enter a valid Nigerian phone number."
            )
            return
        }

        guard let airtimeAmount = Double(amount),
              airtimeAmount >= 50,
              airtimeAmount <= 50000,
              airtimeAmount.isFinite,
              airtimeAmount.rounded() == airtimeAmount else {
            showMessage(
                "Invalid amount",
                "Enter a whole-naira amount between ₦50 and ₦50,000."
            )
            return
        }

        guard transactionPIN.count == 4 else {
            showMessage(
                "Transaction PIN required",
                "Enter your 4-digit transaction PIN."
            )
            return
        }

        loading = true
        defer {
            loading = false
        }

        // Create one unique reference for this purchase attempt.
        let requestRef = "GDAT" + UUID()
            .uuidString
            .replacingOccurrences(of: "-", with: "")
            .uppercased()

        do {
            guard let url = URL(
                string: "https://api.grammardata.com.ng/buy_airtime.php"
            ) else {
                throw APIError.invalidURL
            }

            let body: [String: Any] = [
                "network": selectedNetwork,
                "phone": cleanPhone,
                "amount": Int(airtimeAmount),
                "transaction_pin": transactionPIN,
                "request_ref": requestRef
            ]

            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 70

            request.setValue(
                "application/json",
                forHTTPHeaderField: "Accept"
            )

            request.setValue(
                "application/json",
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

                showMessage(
                    "Status not confirmed",
                    "We could not confirm the request. Check transaction history before trying again. Do not submit another request."
                )
                return
            }

            guard 200..<300 ~= http.statusCode else {
                requestBlocked = true
                transactionPIN = ""
                showMessage(
                    "Status not confirmed",
                    "The server returned HTTP \(http.statusCode). Check transaction history before trying again. Do not submit another request."
                )
                return
            }

            guard let json = try JSONSerialization.jsonObject(
                with: data
            ) as? [String: Any] else {
                requestBlocked = true

                showMessage(
                    "Status not confirmed",
                    "The server response could not be verified. Check transaction history before trying again."
                )
                return
            }

            let accepted = json["success"] as? Bool ?? false
            let status = (
                json["status"] as? String ?? (accepted ? "pending" : "failed")
            ).lowercased()

            let message = json["message"] as? String
                ?? "The server returned HTTP \(http.statusCode)."

            let reference = json["reference"] as? String ?? requestRef

            resultReference = reference

            if status == "successful" {
                resultTitle = "Airtime Successful"
                resultMessage = "\(message)\n\nReference: \(reference)"
                try? await appState.refreshWallet()

            } else if status == "pending" {
                requestBlocked = true
                resultTitle = "Airtime Processing"
                resultMessage = "\(message)\n\nReference: \(reference)\n\nPlease check transaction history. Do not submit again."
                try? await appState.refreshWallet()

            } else {
                resultTitle = "Airtime Failed"
                resultMessage = "\(message)\n\nReference: \(reference)"
                try? await appState.refreshWallet()
            }

            transactionPIN = ""
            showResult = true

        } catch {
            // The server may have accepted the purchase.
            // Never automatically retry an uncertain request.
            requestBlocked = true
            transactionPIN = ""

            showMessage(
                "Status not confirmed",
                "We could not confirm the final result. Please check transaction history before trying again. Do not submit another request."
            )
        }
    }

    // MARK: Result Message

    @MainActor
    private func showMessage(
        _ title: String,
        _ message: String
    ) {
        resultTitle = title
        resultMessage = message
        showResult = true
    }
}
