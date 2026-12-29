import SwiftUI
import UIKit

// MARK: - Main Navigation

struct MainView: View {
    @EnvironmentObject private var appState: AppState
    @AppStorage("grammar_data_dark_mode") private var isDarkMode = false
    @State private var tab = 0

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch tab {
                case 0:
                    HomeView(
                        isDarkMode: $isDarkMode,
                        onProfile: { tab = 3 }
                    )
                case 1:
                    HistoryView()
                case 2:
                    SupportView()
                default:
                    ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            bottomNavigation
        }
        .background(isDarkMode ? GDColor.darkPage : GDColor.pageLight)
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }

    private var bottomNavigation: some View {
        HStack(spacing: 0) {
            navigationItem("Home", icon: "house.fill", index: 0)
            navigationItem("History", icon: "clock.arrow.circlepath", index: 1)
            navigationItem("Support", icon: "questionmark.circle", index: 2)
            navigationItem("Profile", icon: "person.crop.circle", index: 3)
        }
        .padding(.top, 9)
        .padding(.bottom, 5)
        .background(isDarkMode ? GDColor.deepTealDark : GDColor.deepTeal)
    }

    private func navigationItem(
        _ title: String,
        icon: String,
        index: Int
    ) -> some View {
        Button {
            tab = index
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(
                        tab == index ? GDColor.deepTeal : GDColor.warmAmber
                    )
                    .frame(width: 54, height: 29)
                    .background(
                        tab == index ? GDColor.warmAmber : Color.clear
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                Text(title)
                    .font(.system(size: 10, weight: tab == index ? .bold : .medium))
                    .foregroundStyle(.white.opacity(tab == index ? 1 : 0.78))
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}


// MARK: - Home Screen

struct HomeView: View {
    @EnvironmentObject private var appState: AppState

    @Binding var isDarkMode: Bool
    let onProfile: () -> Void

    @State private var loading = false
    @State private var balanceVisible = true
    @State private var showNotifications = false
    @State private var showOpayMessage = false

    private var pageColor: Color {
        isDarkMode ? GDColor.darkPage : GDColor.pageLight
    }

    private var cardColor: Color {
        isDarkMode ? GDColor.darkCard : GDColor.cardWhite
    }

    private var titleColor: Color {
        isDarkMode ? .white : GDColor.ink
    }

    private var subtitleColor: Color {
        isDarkMode ? Color(hex: "B6C7C9") : GDColor.muted
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {

                    // HEADER
                    HStack(spacing: 8) {
                        Button(action: onProfile) {
                            ZStack {
                                Circle()
                                    .fill(
                                        isDarkMode
                                        ? GDColor.darkCard
                                        : Color(hex: "E8EEF8")
                                    )

                                Text(
                                    String(
                                        appState.userName
                                            .trimmingCharacters(in: .whitespaces)
                                            .prefix(1)
                                    )
                                    .uppercased()
                                    .isEmpty ? "G" :
                                    String(
                                        appState.userName
                                            .trimmingCharacters(in: .whitespaces)
                                            .prefix(1)
                                    ).uppercased()
                                )
                                .font(.system(size: 18, weight: .heavy))
                                .foregroundStyle(
                                    isDarkMode
                                    ? GDColor.warmAmber
                                    : GDColor.deepTeal
                                )
                            }
                            .frame(width: 42, height: 42)
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(timeGreeting())
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(subtitleColor)

                            Text(appState.userName)
                                .font(.system(size: 19, weight: .heavy))
                                .foregroundStyle(titleColor)
                                .lineLimit(1)
                        }

                        Spacer()

                        headerButton(
                            icon: isDarkMode ? "sun.max.fill" : "moon.fill"
                        ) {
                            isDarkMode.toggle()
                        }

                        headerButton(icon: "bell") {
                            showNotifications = true
                        }
                    }
                    .padding(.top, 5)

                    // WALLET AND PAGA ACCOUNT
                    walletCard
                        .padding(.top, 14)

                    // SERVICES HEADING
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Explore services")
                                .font(.system(size: 21, weight: .heavy))
                                .foregroundStyle(titleColor)

                            Text("Choose a service to continue")
                                .font(.system(size: 12))
                                .foregroundStyle(subtitleColor)
                        }

                        Spacer()

                        Text("ALL SERVICES")
                            .font(.system(size: 10, weight: .heavy))
                            .tracking(0.5)
                            .foregroundStyle(GDColor.warmAmber)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(GDColor.deepTeal)
                            .clipShape(Capsule())
                    }
                    .padding(.top, 24)

                    // SERVICE GRID
                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 9),
                            GridItem(.flexible(), spacing: 9)
                        ],
                        spacing: 9
                    ) {
                        ServiceCard(
                            title: "Buy Data",
                            description: "Bundles for all networks",
                            icon: "antenna.radiowaves.left.and.right",
                            destination: .data,
                            dark: isDarkMode
                        )

                        ServiceCard(
                            title: "Airtime",
                            description: "Recharge any number",
                            icon: "phone.fill",
                            destination: .airtime,
                            dark: isDarkMode
                        )

                        ServiceCard(
                            title: "Airtime to Cash",
                            description: "Convert airtime value",
                            icon: "arrow.left.arrow.right",
                            destination: .airtimeToCash,
                            dark: isDarkMode
                        )

                        ServiceCard(
                            title: "Pricing",
                            description: "View current rates",
                            icon: "tag.fill",
                            destination: .pricing,
                            dark: isDarkMode
                        )

                        ServiceCard(
                            title: "Watch & Earn",
                            description: "Rewards and videos",
                            icon: "play.rectangle.fill",
                            destination: .watchEarn,
                            dark: isDarkMode
                        )

                        ServiceCard(
                            title: "Developer Site",
                            description: "Tools and API access",
                            icon: "chevron.left.forwardslash.chevron.right",
                            destination: .developer,
                            dark: isDarkMode
                        )
                    }
                    .padding(.top, 14)
                    .padding(.bottom, 18)
                }
                .padding(.horizontal, 18)
            }
            .background(pageColor.ignoresSafeArea())
            .navigationBarHidden(true)
            .refreshable {
                await loadWallet()
            }
            .task {
                await loadWallet()
            }
            .alert("Notifications", isPresented: $showNotifications) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Your notifications will appear here.")
            }
            .alert("OPay", isPresented: $showOpayMessage) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("OPay payment integration will be connected here.")
            }
        }
    }

    // MARK: Wallet Card

    private var walletCard: some View {
        VStack(spacing: 10) {
            HStack {
                Text("TOTAL WALLET BALANCE")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(.white.opacity(0.78))

                Spacer()

                if appState.accountNumber.isEmpty {
                    Button {
                        Task { await loadWallet() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundStyle(GDColor.warmAmber)
                    }
                    .disabled(loading)
                }

                Button {
                    balanceVisible.toggle()
                } label: {
                    Image(systemName: balanceVisible ? "eye" : "eye.slash")
                        .font(.system(size: 17))
                        .foregroundStyle(GDColor.warmAmber)
                }
            }

            HStack(spacing: 10) {

                // BALANCE
                VStack(alignment: .leading, spacing: 13) {
                    Text(
                        balanceVisible
                        ? "₦\(appState.balance)"
                        : "₦ ••••••"
                    )
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)

                    Button {
                        showOpayMessage = true
                    } label: {
                        HStack(spacing: 5) {
                            ZStack {
                                Circle()
                                    .fill(Color(hex: "00A878"))
                                    .frame(width: 17, height: 17)

                                Text("O")
                                    .font(.system(size: 11, weight: .heavy))
                                    .foregroundStyle(.white)
                            }

                            Text("Pay with OPay")
                                .font(.system(size: 10, weight: .bold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(GDColor.deepTeal)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background(GDColor.warmAmber)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // PAGA ACCOUNT
                VStack(alignment: .leading, spacing: 5) {
                    Text("PAGA ACCOUNT")
                        .font(.system(size: 9, weight: .heavy))
                        .tracking(0.5)
                        .foregroundStyle(GDColor.warmAmber)

                    if loading && appState.accountNumber.isEmpty {
                        Text("Loading account...")
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.8))

                    } else if !appState.accountNumber.isEmpty {
                        Text(
                            appState.accountName.isEmpty
                            ? "Account name unavailable"
                            : appState.accountName
                        )
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(2)

                        Text(appState.accountNumber)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        HStack {
                            Text(
                                appState.bankName.isEmpty
                                ? "Paga"
                                : appState.bankName
                            )
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.78))
                            .lineLimit(1)

                            Spacer(minLength: 2)

                            Button {
                                UIPasteboard.general.string = appState.accountNumber
                            } label: {
                                Text("COPY")
                                    .font(.system(size: 8, weight: .heavy))
                                    .foregroundStyle(GDColor.warmAmber)
                            }
                        }

                    } else {
                        Text("No account yet. Tap retry.")
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.78))

                        Button {
                            Task { await loadWallet() }
                        } label: {
                            Text("RETRY ↻")
                                .font(.system(size: 8, weight: .heavy))
                                .foregroundStyle(GDColor.warmAmber)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 9)
                .padding(.vertical, 9)
                .background(GDColor.deepTealDark)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
        .padding(14)
        .background(GDColor.deepTeal)
        .clipShape(RoundedRectangle(cornerRadius: 26))
    }

    // MARK: Header Button

    private func headerButton(
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(
                    isDarkMode ? GDColor.warmAmber : Color(hex: "0871C9")
                )
                .frame(width: 36, height: 36)
                .background(
                    isDarkMode ? GDColor.darkCard : Color(hex: "F0F3FA")
                )
                .clipShape(Circle())
        }
    }

    // MARK: Wallet Refresh

    private func loadWallet() async {
        guard !loading else { return }

        loading = true
        defer { loading = false }

        try? await appState.refreshWallet()
    }

    // MARK: Greeting

    private func timeGreeting() -> String {
        let hour = Calendar.current.component(.hour, from: Date())

        switch hour {
        case 5..<12:
            return "Good morning"
        case 12..<17:
            return "Good afternoon"
        case 17..<22:
            return "Good evening"
        default:
            return "Good night"
        }
    }
}


// MARK: - Service Destinations

enum ServiceDestination: Hashable {
    case data
    case airtime
    case airtimeToCash
    case pricing
    case watchEarn
    case developer
}


// MARK: - Service Card

struct ServiceCard: View {
    let title: String
    let description: String
    let icon: String
    let destination: ServiceDestination
    let dark: Bool

    @ViewBuilder
    private var destinationView: some View {
        switch destination {
        case .data:
            BuyDataView()

        case .airtime:
            BuyAirtimeView()

        default:
            ServiceView(
                title: title,
                destination: destination
            )
        }
    }

    var body: some View {
        NavigationLink {
            destinationView
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 25, weight: .medium))
                    .foregroundStyle(GDColor.warmAmber)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)

                HStack {
                    Text(title)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(dark ? .white : GDColor.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Spacer(minLength: 2)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(GDColor.warmAmber)
                        .frame(width: 19, height: 19)
                        .background(GDColor.deepTeal)
                        .clipShape(Circle())
                }

                Text(description)
                    .font(.system(size: 9))
                    .foregroundStyle(
                        dark ? Color(hex: "B6C7C9") : GDColor.muted
                    )
                    .lineLimit(2)
            }
            .padding(9)
            .frame(maxWidth: .infinity)
            .background(dark ? GDColor.darkCard : GDColor.cardWhite)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(
                color: .black.opacity(dark ? 0 : 0.05),
                radius: 5,
                y: 2
            )
        }
        .buttonStyle(.plain)
    }
}


// MARK: - Service Page

struct ServiceView: View {
    let title: String
    let destination: ServiceDestination

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "rectangle.stack")
                .font(.system(size: 52))
                .foregroundStyle(GDColor.deepTeal)

            Text(title)
                .font(.title.bold())

            Text("This service will be connected to its GRAMMAR DATA feature.")
                .multilineTextAlignment(.center)
                .foregroundStyle(GDColor.muted)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(GDColor.pageLight)
        .navigationTitle(title)
    }
}


// MARK: - History

struct HistoryView: View {
    @EnvironmentObject private var appState: AppState
    @AppStorage("grammar_data_dark_mode") private var isDarkMode = false

    @State private var transactions: [GDTransaction] = []
    @State private var filter = "All"
    @State private var loading = false
    @State private var errorMessage = ""
    @State private var selectedTransaction: GDTransaction?

    private let filters = ["All", "Successful", "Pending", "Failed"]

    private var filteredTransactions: [GDTransaction] {
        guard filter != "All" else { return transactions }
        return transactions.filter {
            $0.status.localizedCaseInsensitiveCompare(filter) == .orderedSame
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    summaryCard
                    filterSelector

                    if loading && transactions.isEmpty {
                        ProgressView("Loading transactions...")
                            .frame(maxWidth: .infinity)
                            .padding(32)
                    } else if !errorMessage.isEmpty && transactions.isEmpty {
                        errorView
                    } else if filteredTransactions.isEmpty {
                        emptyView
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(filteredTransactions) { transaction in
                                transactionRow(transaction)
                            }
                        }
                    }
                }
                .padding(18)
            }
            .background((isDarkMode ? GDColor.darkPage : GDColor.pageLight).ignoresSafeArea())
            .navigationTitle("History")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task { await loadTransactions() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(loading)
                }
            }
            .refreshable {
                await loadTransactions()
            }
            .task {
                await loadTransactions()
            }
            .sheet(item: $selectedTransaction) { transaction in
                GDReceiptView(
                    details: transaction.receiptDetails,
                    isDarkMode: isDarkMode,
                    onDone: { selectedTransaction = nil },
                    onClose: { selectedTransaction = nil }
                )
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
        }
    }

    private var summaryCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text("TOTAL TRANSACTIONS")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.white.opacity(0.78))
                Text("\(transactions.count)")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(.white)
            }
            Spacer()
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 32, weight: .medium))
                .foregroundStyle(GDColor.warmAmber)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GDColor.deepTeal)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var filterSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(filters, id: \.self) { option in
                    Button {
                        filter = option
                    } label: {
                        Text(option)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(filter == option ? .white : GDColor.muted)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 9)
                            .background(filter == option ? GDColor.deepTeal : historyCardColor)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var errorView: some View {
        VStack(spacing: 10) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 30))
                .foregroundStyle(GDColor.warmAmber)
            Text(errorMessage)
                .font(.system(size: 13))
                .foregroundStyle(historyTextColor)
                .multilineTextAlignment(.center)
            Button("Try Again") {
                Task { await loadTransactions() }
            }
            .buttonStyle(.borderedProminent)
            .tint(GDColor.deepTeal)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(historyCardColor)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var emptyView: some View {
        VStack(spacing: 9) {
            Image(systemName: "clock")
                .font(.system(size: 38))
                .foregroundStyle(GDColor.deepTeal)
            Text("No Transactions Found")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(historyTextColor)
            Text("Your wallet activity will appear here.")
                .font(.system(size: 12))
                .foregroundStyle(GDColor.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(historyCardColor)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func transactionRow(_ transaction: GDTransaction) -> some View {
        Button {
            selectedTransaction = transaction
        } label: {
            HStack(spacing: 11) {
                Image(systemName: "nairasign.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(GDColor.deepTeal)

                VStack(alignment: .leading, spacing: 4) {
                    Text(transaction.description.isEmpty
                         ? transaction.type.replacingOccurrences(of: "_", with: " ").uppercased()
                         : transaction.description)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(historyTextColor)
                        .lineLimit(1)
                    Text(transaction.createdAt)
                        .font(.system(size: 10))
                        .foregroundStyle(GDColor.muted)
                    Text(transaction.reference)
                        .font(.system(size: 9))
                        .foregroundStyle(GDColor.muted)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 5) {
                    Text("₦\(transaction.amount)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(historyTextColor)
                    Text(transaction.status.capitalized)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(statusColor(transaction.status))
                }
            }
            .padding(13)
            .background(historyCardColor)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private var historyCardColor: Color {
        isDarkMode ? GDColor.darkCard : GDColor.cardWhite
    }

    private var historyTextColor: Color {
        isDarkMode ? .white : GDColor.ink
    }

    private func statusColor(_ status: String) -> Color {
        switch status.lowercased() {
        case "successful": return Color(hex: "21865A")
        case "failed": return Color(hex: "D64B4B")
        default: return Color(hex: "D18A24")
        }
    }

    @MainActor
    private func loadTransactions() async {
        guard !loading else { return }
        guard let token = appState.token, !token.isEmpty else {
            errorMessage = "Your session has expired. Please log in again."
            return
        }

        loading = true
        errorMessage = ""
        defer { loading = false }

        do {
            guard let url = URL(string: "https://api.grammardata.com.ng/transactions.php") else {
                throw APIError.invalidURL
            }
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = 20
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }
            guard 200..<300 ~= http.statusCode else {
                throw APIError.server
            }
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw APIError.invalidResponse
            }
            guard json["success"] as? Bool == true else {
                throw APIError.message(json["message"] as? String ?? "Unable to load transactions.")
            }

            let rows = json["transactions"] as? [[String: Any]] ?? []
            transactions = rows.compactMap { row in
                guard let reference = row["reference"] as? String,
                      !reference.isEmpty else { return nil }
                return GDTransaction(
                    reference: reference,
                    type: row["type"] as? String ?? "",
                    amount: String(describing: row["amount"] ?? "0"),
                    status: row["status"] as? String ?? "",
                    description: row["description"] as? String ?? "",
                    serviceNetwork: row["service_network"] as? String ?? "",
                    recipient: row["recipient"] as? String ?? "",
                    packageName: row["package_name"] as? String ?? "",
                    dataSize: row["data_size"] as? String ?? "",
                    validity: row["validity"] as? String ?? "",
                    createdAt: row["created_at"] as? String ?? ""
                )
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct GDTransaction: Identifiable {
    var id: String { reference }
    let reference: String
    let type: String
    let amount: String
    let status: String
    let description: String
    let serviceNetwork: String
    let recipient: String
    let packageName: String
    let dataSize: String
    let validity: String
    let createdAt: String

    var receiptDetails: GDReceiptDetails {
        let isAirtime = "\(type) \(description) \(packageName)"
            .localizedCaseInsensitiveContains("airtime")
        let formattedAmount = amount.hasPrefix("₦") ? amount : "₦\(amount)"
        let plan: String

        if isAirtime {
            plan = packageName.isEmpty ? "Airtime \(formattedAmount)" : packageName
        } else {
            let planParts = [dataSize, packageName].filter { !$0.isEmpty }
            plan = planParts.isEmpty ? "—" : planParts.joined(separator: " • ")
        }

        return GDReceiptDetails(
            serviceType: isAirtime ? "airtime" : "data",
            status: status,
            network: serviceNetwork.isEmpty ? "—" : serviceNetwork,
            phone: recipient.isEmpty ? "—" : recipient,
            plan: plan,
            validity: validity.isEmpty ? "—" : validity,
            amount: formattedAmount,
            reference: reference,
            date: createdAt.isEmpty ? "—" : createdAt,
            message: ""
        )
    }
}


// MARK: - Support

struct SupportView: View {
    var body: some View {
        NavigationStack {
            List {
                Button("AI Assistant") {}

                Link(
                    "Visit Website",
                    destination: URL(string: "https://grammardata.com.ng")!
                )

                Link(
                    "Terms of Service",
                    destination: URL(string: "https://grammardata.com.ng/terms-of-service.html")!
                )

                Link(
                    "Privacy Policy",
                    destination: URL(string: "https://grammardata.com.ng/privacy-policy.html")!
                )
            }
            .navigationTitle("Support")
        }
    }
}


// MARK: - Profile

struct ProfileView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showLogout = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Account") {
                    LabeledContent("Name", value: appState.userName)
                    LabeledContent("Phone", value: appState.userPhone)
                    LabeledContent("Email", value: appState.userEmail)
                }

                Section("Security") {
                    Button("Change Password") {}
                    Button("Change Transaction PIN") {}
                }

                Section {
                    Button("Sign Out", role: .destructive) {
                        showLogout = true
                    }
                }
            }
            .navigationTitle("Profile")
            .confirmationDialog(
                "Sign out?",
                isPresented: $showLogout
            ) {
                Button("Sign Out", role: .destructive) {
                    appState.logout()
                }

                Button("Cancel", role: .cancel) {}
            }
        }
    }
}
