import SwiftUI
import UIKit
import ContactsUI

private struct AirtimeCashNetwork: Identifiable {
    let name: String
    let rate: Int
    let color: Color

    var id: String { name }
}

private struct AirtimeCashAdmin: Identifiable {
    let id: String
    let name: String
    let phone: String
}

private enum AirtimeCashWarningLanguage: String, CaseIterable, Identifiable {
    case ha = "HA"
    case en = "EN"
    case ar = "AR"
    case yo = "YO"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ha: return "Hausa"
        case .en: return "English"
        case .ar: return "العربية"
        case .yo: return "Yorùbá"
        }
    }

    var warningTitle: String {
        switch self {
        case .ha: return "Gargaɗi / Sanarwa"
        case .en: return "Important Warning"
        case .ar: return "تنبيه هام / تحذير"
        case .yo: return "Ìkilọ̀ Nípataki"
        }
    }

    var message: String {
        switch self {
        case .ha:
            return "Cikin girmamawa: Kira Admin a waya idan ka jira minti 2 bayan aikawa ba a baka amsa ba, ko ka zaɓi wani Admin ɗin da ke kan layi."
        case .en:
            return "Please call the Admin on phone if you wait 2 minutes after sending without receiving a response, or switch to another available Admin."
        case .ar:
            return "يرجى الاتصال بالمسؤول عبر الهاتف إذا انتظرت لمدة دقيقتين بعد الإرسال دون تلقي رد، أو الانتقال إلى مسؤول آخر متاح."
        case .yo:
            return "Jọ̀wọ́ pe Admin lórí fóònù bí o ba dúró fún ìṣẹ́jú méjì lẹ́yìn tí o ránṣẹ́ láìrí ìfèsì, tàbí kí o tẹ̀síwájú pẹ̀lú Admin mìíràn."
        }
    }

    var understandTitle: String {
        switch self {
        case .ha: return "NA FAHIMTA"
        case .en: return "I UNDERSTAND"
        case .ar: return "لقد فهمت"
        case .yo: return "MO MỌ̀"
        }
    }
}

struct AirtimeToCashView: View {
    @Environment(\.openURL) private var openURL
    @AppStorage("grammar_data_dark_mode") private var storedDarkMode = false

    private let isDarkMode: Bool
    private let networks = [
        AirtimeCashNetwork(name: "MTN", rate: 85, color: Color(red: 1, green: 0.70, blue: 0)),
        AirtimeCashNetwork(name: "Airtel", rate: 82, color: Color(red: 0.90, green: 0.22, blue: 0.20)),
        AirtimeCashNetwork(name: "Glo", rate: 80, color: Color(red: 0.26, green: 0.63, blue: 0.29)),
        AirtimeCashNetwork(name: "9mobile", rate: 80, color: Color(red: 0, green: 0.54, blue: 0.46))
    ]
    private let banks = [
        "OPay Digital Services", "PalmPay", "Moniepoint Microfinance Bank",
        "Kuda Microfinance Bank", "Guaranty Trust Bank (GTBank)", "Access Bank",
        "Zenith Bank", "First Bank of Nigeria", "United Bank for Africa (UBA)",
        "First City Monument Bank (FCMB)", "Union Bank of Nigeria", "Fidelity Bank",
        "Sterling Bank", "Stanbic IBTC Bank", "Wema Bank / ALAT", "Polaris Bank",
        "Jaiz Bank", "Keystone Bank", "EcoBank Nigeria", "Unity Bank",
        "Heritage Bank", "TAJ Bank"
    ]

    @State private var selectedNetwork = "MTN"
    @State private var amountText = ""
    @State private var senderPhone = ""
    @State private var accountNumber = ""
    @State private var accountName = ""
    @State private var selectedBank = "OPay Digital Services"
    @State private var warningLanguage: AirtimeCashWarningLanguage = .ha
    @State private var showWarningPopup = false
    @State private var didShowWarningPopup = false
    @State private var admins: [AirtimeCashAdmin] = []
    @State private var loadingAdmins = false
    @State private var adminError = ""
    @State private var showPhonePicker = false
    @State private var showAccountPicker = false
    @State private var errorMessage = ""
    @State private var showError = false

    init(isDarkMode: Bool) {
        self.isDarkMode = isDarkMode
    }

    private var darkMode: Bool { isDarkMode || storedDarkMode }
    private var pageColor: Color { darkMode ? Color(hex: "101D22") : Color(hex: "F4F6F3") }
    private var cardColor: Color { darkMode ? Color(hex: "1B3037") : .white }
    private var primaryText: Color { darkMode ? .white : Color(hex: "19343A") }
    private var secondaryText: Color { darkMode ? Color(hex: "B5C4C5") : Color(hex: "7C8B8D") }
    private var accentText: Color { darkMode ? Color(hex: "D8AE52") : Color(hex: "1D4450") }
    private var currentNetwork: AirtimeCashNetwork {
        networks.first(where: { $0.name == selectedNetwork }) ?? networks[0]
    }
    private var amount: Double { Double(amountText) ?? 0 }
    private var cashValue: Double { amount * Double(currentNetwork.rate) / 100 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerBanner
                networkPicker
                amountEntry
                senderPhoneEntry
                if !senderPhone.isEmpty {
                    paymentAccountFields
                }
                conversionSummary
                warningBanner
                adminSection
                howItWorks
            }
            .padding(20)
        }
        .background(pageColor.ignoresSafeArea())
        .navigationTitle("Airtime to Cash")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(pageColor, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .onAppear {
            if !didShowWarningPopup {
                didShowWarningPopup = true
                showWarningPopup = true
            }
            if admins.isEmpty && !loadingAdmins {
                Task { await loadAdmins() }
            }
        }
        .sheet(isPresented: $showWarningPopup) {
            warningPopup
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showPhonePicker) {
            AirtimeCashContactPicker { number in
                senderPhone = normalizedContactPhone(number)
            }
        }
        .sheet(isPresented: $showAccountPicker) {
            AirtimeCashContactPicker { number in
                accountNumber = String(number.filter(\.isNumber).prefix(10))
            }
        }
        .alert("Airtime to Cash", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }

    private var headerBanner: some View {
        HStack(spacing: 14) {
            Image(systemName: "arrow.left.arrow.right")
                .font(.system(size: 25, weight: .semibold))
                .foregroundStyle(accentText)
                .frame(width: 46, height: 46)
                .background(accentText.opacity(0.15), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text("Convert Airtime to Wallet / Cash")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(primaryText)
                Text("Instant airtime conversion directly to your account.")
                    .font(.system(size: 12))
                    .foregroundStyle(secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(cardColor, in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.05), radius: 2, y: 1)
    }

    private var networkPicker: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionTitle("Select Network")
            HStack(spacing: 8) {
                ForEach(networks) { network in
                    let selected = selectedNetwork == network.name
                    Button {
                        selectedNetwork = network.name
                    } label: {
                        VStack(spacing: 3) {
                            Text(network.name)
                                .font(.system(size: 14, weight: .bold))
                            Text("\(network.rate)%")
                                .font(.system(size: 11, weight: .semibold))
                                .opacity(selected ? 0.9 : 0.75)
                        }
                        .foregroundStyle(selected ? .white : primaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(selected ? network.color : cardColor, in: RoundedRectangle(cornerRadius: 14))
                        .overlay {
                            if !selected {
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(secondaryText.opacity(0.3), lineWidth: 1)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var amountEntry: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionTitle("Enter Airtime Amount")
            TextField("e.g. 1000", text: $amountText)
                .keyboardType(.numberPad)
                .padding(14)
                .background(cardColor, in: RoundedRectangle(cornerRadius: 14))
                .overlay {
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(secondaryText.opacity(0.35), lineWidth: 1)
                }
                .onChange(of: amountText) { value in
                    amountText = String(value.filter(\.isNumber).prefix(6))
                }
            HStack(spacing: 8) {
                ForEach([1000, 2000, 5000, 10000], id: \.self) { preset in
                    Button {
                        amountText = String(preset)
                    } label: {
                        Text("₦\(preset)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(accentText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .overlay {
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(accentText.opacity(0.45), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var senderPhoneEntry: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionTitle("Your Sender Phone Number")
            HStack(spacing: 8) {
                TextField("08012345678", text: $senderPhone)
                    .keyboardType(.phonePad)
                    .onChange(of: senderPhone) { value in
                        senderPhone = String(value.filter { $0.isNumber || $0 == "+" }.prefix(14))
                    }
                contactButton("Pick Phone Contact") { showPhonePicker = true }
            }
            .padding(14)
            .background(cardColor, in: RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(secondaryText.opacity(0.35), lineWidth: 1)
            }
        }
    }

    private var paymentAccountFields: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Payment Account Details")
            HStack(spacing: 8) {
                TextField("e.g. 0123456789", text: $accountNumber)
                    .keyboardType(.numberPad)
                    .onChange(of: accountNumber) { value in
                        accountNumber = String(value.filter(\.isNumber).prefix(11))
                    }
                contactButton("Pick Account Contact") { showAccountPicker = true }
            }
            .fieldCard(cardColor: cardColor, borderColor: secondaryText.opacity(0.35))

            Menu {
                ForEach(banks, id: \.self) { bank in
                    Button(bank) { selectedBank = bank }
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Select Bank Name")
                            .font(.system(size: 11))
                            .foregroundStyle(secondaryText)
                        Text(selectedBank)
                            .font(.system(size: 14))
                            .foregroundStyle(primaryText)
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .foregroundStyle(accentText)
                }
                .padding(14)
                .background(cardColor, in: RoundedRectangle(cornerRadius: 14))
                .overlay {
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(secondaryText.opacity(0.35), lineWidth: 1)
                }
            }

            TextField("e.g. NASIR UMAR", text: $accountName)
                .textInputAutocapitalization(.characters)
                .padding(14)
                .fieldCard(cardColor: cardColor, borderColor: secondaryText.opacity(0.35))
        }
    }

    private var conversionSummary: some View {
        VStack(spacing: 8) {
            summaryRow("Airtime Value:", value: naira(amount), valueColor: primaryText)
            summaryRow("Conversion Rate:", value: "\(currentNetwork.rate)%", valueColor: currentNetwork.color)
            Rectangle()
                .fill(accentText.opacity(0.2))
                .frame(height: 1)
            HStack {
                Text("You Will Receive:")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(primaryText)
                Spacer()
                Text(naira(cashValue))
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(accentText)
            }
        }
        .padding(16)
        .background(accentText.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(accentText.opacity(0.3), lineWidth: 1)
        }
    }

    private var warningBanner: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                Text(warningLanguage.warningTitle)
                    .font(.system(size: 13, weight: .bold))
                Spacer()
                Image(systemName: "globe")
                ForEach(AirtimeCashWarningLanguage.allCases) { language in
                    Button(language.rawValue) {
                        warningLanguage = language
                    }
                    .font(.system(size: 10, weight: warningLanguage == language ? .heavy : .regular))
                    .opacity(warningLanguage == language ? 1 : 0.55)
                }
            }
            .font(.system(size: 13, weight: .semibold))
            Text(warningLanguage.message)
                .font(.system(size: 12, weight: .medium))
                .lineSpacing(3)
        }
        .foregroundStyle(Color(red: 0.52, green: 0.39, blue: 0.02))
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 1, green: 0.95, blue: 0.80), in: RoundedRectangle(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color(red: 1, green: 0.76, blue: 0.03), lineWidth: 1)
        }
    }

    private var adminSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Submit Request to Support Admin")
            if loadingAdmins {
                ProgressView()
                    .tint(accentText)
                    .frame(maxWidth: .infinity)
                    .padding(12)
            } else if admins.isEmpty {
                if !adminError.isEmpty {
                    Text(adminError)
                        .font(.system(size: 12))
                        .foregroundStyle(secondaryText)
                }
                fallbackAdminButton
                if !adminError.isEmpty {
                    Button("Try loading admins again") {
                        Task { await loadAdmins() }
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(accentText)
                }
            } else {
                ForEach(admins) { admin in
                    adminCard(admin)
                }
            }
        }
    }

    private var fallbackAdminButton: some View {
        Button {
            sendToWhatsApp(phone: "2347039239663")
        } label: {
            Text("Convert via WhatsApp Admin")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(Color(red: 0.15, green: 0.83, blue: 0.40), in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var howItWorks: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("How Airtime to Cash Works:")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(primaryText)
            Text("1. Select network & enter airtime amount.\n2. Enter phone number, account number, bank & account name.\n3. Tap WhatsApp to send conversion details to Admin.\n4. Admin will provide transfer details & credit your account.\n5. If no response after 2 minutes, call Admin on phone directly.")
                .font(.system(size: 12))
                .lineSpacing(4)
                .foregroundStyle(secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(cardColor, in: RoundedRectangle(cornerRadius: 16))
    }

    private var warningPopup: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                Text(warningLanguage.warningTitle)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(primaryText)
            }
            HStack(spacing: 6) {
                ForEach(AirtimeCashWarningLanguage.allCases) { language in
                    Button(language.title) {
                        warningLanguage = language
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(warningLanguage == language ? .white : accentText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 7)
                    .background(warningLanguage == language ? accentText : accentText.opacity(0.1), in: Capsule())
                }
            }
            Text(warningLanguage.message)
                .font(.system(size: 13, weight: .medium))
                .lineSpacing(4)
                .foregroundStyle(primaryText)
            Button {
                showWarningPopup = false
            } label: {
                Text(warningLanguage.understandTitle)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(accentText, in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
        .padding(22)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(pageColor.ignoresSafeArea())
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(primaryText)
    }

    private func summaryRow(_ title: String, value: String, valueColor: Color) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(secondaryText)
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(valueColor)
        }
    }

    private func contactButton(_ description: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: "person.crop.circle")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(accentText)
        }
        .accessibilityLabel(description)
    }

    private func adminCard(_ admin: AirtimeCashAdmin) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text(admin.name)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(primaryText)
                Text(admin.phone)
                    .font(.system(size: 12))
                    .foregroundStyle(secondaryText)
            }
            Spacer(minLength: 3)
            Button {
                sendToWhatsApp(phone: admin.phone)
            } label: {
                Text("WhatsApp")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 10)
                    .background(Color(red: 0.15, green: 0.83, blue: 0.40), in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            Button {
                openPhone(admin.phone)
            } label: {
                Image(systemName: "phone.fill")
                    .foregroundStyle(accentText)
                    .frame(width: 36, height: 40)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Call \(admin.name)")
        }
        .padding(12)
        .background(cardColor, in: RoundedRectangle(cornerRadius: 14))
    }

    @MainActor
    private func loadAdmins() async {
        loadingAdmins = true
        adminError = ""
        defer { loadingAdmins = false }

        let addresses = [
            "https://api.grammardata.com.ng/admin/support_admins.php?action=get_json",
            "https://api.grammardata.com.ng/support_admins.php"
        ]
        var lastError = "Could not load support admins from server."

        for address in addresses {
            guard let url = URL(string: address) else { continue }
            do {
                var request = URLRequest(url: url)
                request.httpMethod = "GET"
                request.timeoutInterval = 12
                request.setValue("application/json", forHTTPHeaderField: "Accept")
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse,
                      (200...299).contains(http.statusCode) else {
                    lastError = "Server returned an error. Please try again."
                    continue
                }
                let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
                let rows = json["admins"] as? [[String: Any]] ?? []
                let parsed = rows.compactMap { row -> AirtimeCashAdmin? in
                    let phone = (row["phone"] as? String ?? "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !phone.isEmpty else { return nil }
                    return AirtimeCashAdmin(
                        id: "\(row["id"] ?? phone)",
                        name: row["name"] as? String ?? "Grammar Admin",
                        phone: phone
                    )
                }
                if (json["success"] as? Bool ?? true) || json["status"] as? String == "success" {
                    admins = parsed
                    adminError = parsed.isEmpty ? "No support admins available right now." : ""
                    return
                }
                lastError = json["message"] as? String ?? lastError
            } catch {
                lastError = error.localizedDescription
            }
        }

        admins = []
        adminError = lastError
    }

    private func sendToWhatsApp(phone: String) {
        let digits = phone.filter(\.isNumber)
        let target = digits.hasPrefix("0") ? "234" + String(digits.dropFirst()) : digits
        guard !target.isEmpty else {
            presentError("This admin does not have a valid phone number.")
            return
        }

        var accountDetails = [String]()
        if !accountNumber.isEmpty { accountDetails.append("• Account Number: \(accountNumber)") }
        if !selectedBank.isEmpty { accountDetails.append("• Bank Name: \(selectedBank)") }
        if !accountName.isEmpty { accountDetails.append("• Account Name: \(accountName)") }

        var message = """
        Salam Admin, I want to convert Airtime to Cash for my account.

        • Network: \(currentNetwork.name)
        • Airtime Amount: \(naira(amount))
        • Cash Value: \(naira(cashValue)) (\(currentNetwork.rate)%)
        """
        if !senderPhone.isEmpty { message += "\n• Sender Phone Number: \(senderPhone)" }
        if !accountDetails.isEmpty {
            message += "\n\n[ACCOUNT DETAILS FOR PAYMENT]\n\(accountDetails.joined(separator: "\n"))"
        }
        message += "\n\nPlease send transfer instructions and process my payment."

        var components = URLComponents()
        components.scheme = "https"
        components.host = "wa.me"
        components.path = "/\(target)"
        components.queryItems = [URLQueryItem(name: "text", value: message)]
        guard let url = components.url else {
            presentError("Could not prepare the WhatsApp message.")
            return
        }
        openURL(url) { result in
            if case .discarded = result {
                presentError("Could not open WhatsApp.")
            }
        }
    }

    private func openPhone(_ phone: String) {
        let digits = phone.filter { $0.isNumber || $0 == "+" }
        guard let url = URL(string: "tel:\(digits)"), !digits.isEmpty else {
            presentError("This admin does not have a valid phone number.")
            return
        }
        openURL(url) { result in
            if case .discarded = result {
                presentError("Could not open the phone dialer.")
            }
        }
    }

    private func presentError(_ message: String) {
        errorMessage = message
        showError = true
    }

    private func naira(_ value: Double) -> String {
        "₦" + String(format: "%,.2f", value)
    }

    private func normalizedContactPhone(_ phone: String) -> String {
        let value = String(phone.filter { $0.isNumber || $0 == "+" }.prefix(14))
        return value.hasPrefix("+234") ? "0" + String(value.dropFirst(4)) : value
    }
}

private extension View {
    func fieldCard(cardColor: Color, borderColor: Color) -> some View {
        padding(14)
            .background(cardColor, in: RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(borderColor, lineWidth: 1)
            }
    }
}

private struct AirtimeCashContactPicker: UIViewControllerRepresentable {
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
        private let onSelect: (String) -> Void

        init(onSelect: @escaping (String) -> Void) {
            self.onSelect = onSelect
        }

        func contactPicker(_ picker: CNContactPickerViewController, didSelect contactProperty: CNContactProperty) {
            guard let phone = contactProperty.value as? CNPhoneNumber else { return }
            onSelect(phone.stringValue)
        }
    }
}
