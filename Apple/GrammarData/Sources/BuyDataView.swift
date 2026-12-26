import SwiftUI

// MARK: - Data Package Model

struct GDDataPackage: Identifiable {
    let id: Int
    let network: String
    let packageName: String
    let dataSize: String
    let validity: String
    let price: String
    let networkId: Int
    let publicPlanId: String
}

// MARK: - Buy Data View

struct BuyDataView: View {

    @EnvironmentObject private var appState: AppState

    @AppStorage("grammar_data_dark_mode")
    private var isDarkMode = false

    @State private var packages: [GDDataPackage] = []
    @State private var selectedNetwork = "MTN"
    @State private var loading = false
    @State private var errorMessage = ""
    @State private var selectedPackageID: Int?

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

    private var filteredPackages: [GDDataPackage] {
        packages.filter {
            $0.network.trimmingCharacters(in: .whitespacesAndNewlines)
                .localizedCaseInsensitiveCompare(selectedNetwork) == .orderedSame
        }
    }

    // MARK: Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                header

                networkSelector

                packageSection

            }
            .padding(18)
        }
        .background(pageColor.ignoresSafeArea())
        .navigationTitle("Buy Data")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if packages.isEmpty {
                await loadPackages()
            }
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Buy Data")
                .font(.system(size: 26, weight: .heavy))
                .foregroundStyle(titleColor)

            Text("Choose your network and preferred data plan.")
                .font(.system(size: 13))
                .foregroundStyle(GDColor.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Network Selector

    private var networkSelector: some View {
        VStack(alignment: .leading, spacing: 12) {

            Text("SELECT NETWORK")
                .font(.system(size: 11, weight: .heavy))
                .tracking(0.8)
                .foregroundStyle(GDColor.muted)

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
            selectedPackageID = nil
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

    // MARK: Package Section

    private var packageSection: some View {
        VStack(alignment: .leading, spacing: 13) {

            HStack {
                Text("\(selectedNetwork) Data Plans")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(titleColor)

                Spacer()

                Button {
                    Task {
                        await loadPackages()
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(GDColor.deepTeal)
                }
                .disabled(loading)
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
                VStack(spacing: 10) {
                    ForEach(filteredPackages) { item in
                        packageCard(item)
                    }
                }
            }

            Text("Select a data plan to view it. Purchase functionality will be added next.")
                .font(.system(size: 11))
                .foregroundStyle(GDColor.muted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 5)
        }
    }

    // MARK: Package Card

    private func packageCard(_ item: GDDataPackage) -> some View {
        let selected = selectedPackageID == item.id

        return Button {
            selectedPackageID = selected ? nil : item.id
        } label: {
            VStack(alignment: .leading, spacing: 12) {

                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(
                            item.dataSize.isEmpty
                            ? item.packageName
                            : item.dataSize
                        )
                        .font(.system(size: 19, weight: .heavy))
                        .foregroundStyle(titleColor)

                        Text(item.packageName)
                            .font(.system(size: 11))
                            .foregroundStyle(GDColor.muted)
                    }

                    Spacer()

                    Text("₦\(item.price)")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(
                            isDarkMode ? GDColor.warmAmber : GDColor.deepTeal
                        )
                }

                HStack {
                    Label(
                        item.validity.isEmpty
                        ? "Validity unavailable"
                        : item.validity,
                        systemImage: "clock"
                    )
                    .font(.system(size: 11))
                    .foregroundStyle(GDColor.muted)

                    Spacer()

                    Image(
                        systemName: selected
                        ? "checkmark.circle.fill"
                        : "circle"
                    )
                    .foregroundStyle(
                        selected ? GDColor.warmAmber : GDColor.muted
                    )
                }

                if selected {
                    Text("SELECTED")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(0.7)
                        .foregroundStyle(GDColor.warmAmber)
                }
            }
            .padding(15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                selected
                ? GDColor.deepTeal.opacity(0.12)
                : cardColor
            )
            .overlay {
                RoundedRectangle(cornerRadius: 15)
                    .stroke(
                        selected ? GDColor.warmAmber : Color.clear,
                        lineWidth: 1.5
                    )
            }
            .clipShape(RoundedRectangle(cornerRadius: 15))
        }
        .buttonStyle(.plain)
    }

    // MARK: Empty View

    private var emptyView: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray")
                .font(.system(size: 32))
                .foregroundStyle(GDColor.muted)

            Text("No packages available")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(titleColor)

            Text("There are currently no plans for \(selectedNetwork).")
                .font(.system(size: 12))
                .foregroundStyle(GDColor.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(25)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: Error View

    private var errorView: some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 34))
                .foregroundStyle(GDColor.warmAmber)

            Text(errorMessage)
                .font(.system(size: 13))
                .foregroundStyle(titleColor)
                .multilineTextAlignment(.center)

            Button("Try Again") {
                Task {
                    await loadPackages()
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(GDColor.deepTeal)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 16))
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

    // MARK: Load Packages From Server

    @MainActor
    private func loadPackages() async {

        guard !loading else { return }

        guard let token = appState.token, !token.isEmpty else {
            errorMessage = "Please log in again. Your session is missing."
            return
        }

        loading = true
        errorMessage = ""

        defer {
            loading = false
        }

        do {
            guard let url = URL(
                string: "https://api.grammardata.com.ng/data_packages.php"
            ) else {
                throw APIError.invalidURL
            }

            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = 20

            request.setValue(
                "application/json",
                forHTTPHeaderField: "Accept"
            )

            request.setValue(
                "Bearer \(token)",
                forHTTPHeaderField: "Authorization"
            )

            let (data, response) = try await URLSession.shared.data(
                for: request
            )

            guard let http = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }

            guard 200..<300 ~= http.statusCode else {
                throw APIError.server
            }

            guard let json = try JSONSerialization.jsonObject(
                with: data
            ) as? [String: Any] else {
                throw APIError.invalidResponse
            }

            guard json["success"] as? Bool == true else {
                throw APIError.message(
                    json["message"] as? String ?? "Unable to load data plans."
                )
            }

            let rows = json["packages"] as? [[String: Any]] ?? []

            let loadedPackages = rows.compactMap { item -> GDDataPackage? in

                guard let id = (item["id"] as? NSNumber)?.intValue else {
                    return nil
                }

                return GDDataPackage(
                    id: id,
                    network: item["network"] as? String ?? "",
                    packageName: item["package_name"] as? String ?? "",
                    dataSize: item["data_size"] as? String ?? "",
                    validity: item["validity"] as? String ?? "",
                    price: String(describing: item["price"] ?? "0"),
                    networkId: (item["network_id"] as? NSNumber)?.intValue ?? 0,
                    publicPlanId: item["public_plan_id"] as? String ?? ""
                )
            }

            packages = loadedPackages

            if packages.isEmpty {
                errorMessage = "The server returned no data packages."
            }

        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
