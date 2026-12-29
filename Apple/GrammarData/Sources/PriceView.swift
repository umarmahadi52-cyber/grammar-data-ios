import SwiftUI

private struct PriceDataPackage: Identifiable, Decodable {
    let id: Int
    let network: String
    let packageName: String
    let dataSize: String
    let validity: String
    let price: String
    let networkId: Int
    let publicPlanId: String

    enum CodingKeys: String, CodingKey {
        case id, network, validity, price
        case packageName = "package_name"
        case dataSize = "data_size"
        case networkId = "network_id"
        case publicPlanId = "public_plan_id"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(Int.self, forKey: .id) ?? 0
        network = try c.decodeIfPresent(String.self, forKey: .network) ?? ""
        packageName = try c.decodeIfPresent(String.self, forKey: .packageName) ?? ""
        dataSize = try c.decodeIfPresent(String.self, forKey: .dataSize) ?? ""
        validity = try c.decodeIfPresent(String.self, forKey: .validity) ?? ""
        price = try c.decodeIfPresent(String.self, forKey: .price) ?? ""
        networkId = try c.decodeIfPresent(Int.self, forKey: .networkId) ?? 0
        publicPlanId = try c.decodeIfPresent(String.self, forKey: .publicPlanId) ?? ""
    }
}

private struct PricePackagesResponse: Decodable {
    let success: Bool
    let message: String?
    let role: String?
    let packages: [PriceDataPackage]?
}

@MainActor
private final class PriceScreenModel: ObservableObject {
    @Published var packages: [PriceDataPackage] = []
    @Published var isLoading = false
    @Published var errorMessage = ""

    private static var cachedPackages: [PriceDataPackage] = []

    func load(token: String, forceRefresh: Bool = false) async {
        guard !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Please log in again to view prices."
            return
        }

        if !forceRefresh && !Self.cachedPackages.isEmpty {
            packages = Self.cachedPackages
            return
        }

        isLoading = true
        errorMessage = ""
        defer { isLoading = false }

        guard let url = URL(string: "https://api.grammardata.com.ng/data_packages.php") else {
            errorMessage = "Invalid server address."
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                errorMessage = "Invalid server response. Please try again."
                return
            }

            let result = try JSONDecoder().decode(PricePackagesResponse.self, from: data)
            guard (200...299).contains(http.statusCode), result.success else {
                errorMessage = result.message ?? "Unable to load data packages."
                if !Self.cachedPackages.isEmpty {
                    packages = Self.cachedPackages
                    errorMessage = ""
                }
                return
            }

            packages = result.packages ?? []
            Self.cachedPackages = packages
        } catch {
            if !Self.cachedPackages.isEmpty {
                packages = Self.cachedPackages
            } else {
                errorMessage = error.localizedDescription.isEmpty
                    ? "Network error. Please try again."
                    : error.localizedDescription
            }
        }
    }
}

struct PriceView: View {
    let token: String
    let isDarkMode: Bool
    let onBack: () -> Void

    @StateObject private var model = PriceScreenModel()
    @State private var selectedNetwork = "ALL"
    @State private var selectedSection = 0

    private let networks = ["ALL", "MTN", "GLO", "9MOBILE", "AIRTEL"]

    private var pageBackground: Color {
        isDarkMode ? Color(red: 16/255, green: 29/255, blue: 34/255) : Color(red: 244/255, green: 246/255, blue: 243/255)
    }
    private var cardBackground: Color {
        isDarkMode ? Color(red: 27/255, green: 48/255, blue: 55/255) : .white
    }
    private var primaryText: Color {
        isDarkMode ? .white : Color(red: 25/255, green: 52/255, blue: 58/255)
    }
    private var secondaryText: Color {
        isDarkMode ? Color(red: 181/255, green: 196/255, blue: 197/255) : Color(red: 124/255, green: 139/255, blue: 141/255)
    }
    private var accent: Color {
        isDarkMode ? Color(red: 183/255, green: 208/255, blue: 199/255) : Color(red: 29/255, green: 68/255, blue: 80/255)
    }

    private var filteredPackages: [PriceDataPackage] {
        model.packages.filter {
            selectedNetwork == "ALL" || normalizedNetwork($0.network) == selectedNetwork
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            VStack(alignment: .leading, spacing: 4) {
                Text("Packages and prices available for your account")
                    .font(.system(size: 13))
                    .foregroundStyle(secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 3)
            .padding(.bottom, 12)

            Picker("Price section", selection: $selectedSection) {
                Text("PLANS").tag(0)
                Text("NETWORK IDs").tag(1)
            }
            .pickerStyle(.segmented)
            .tint(accent)
            .padding(.bottom, 12)

            if selectedSection == 1 {
                networkIDsList
            } else {
                plansContent
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .background(pageBackground.ignoresSafeArea())
        .task {
            await model.load(token: token)
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Button(action: onBack) {
                Text("‹ Back")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(accent)
            }

            Spacer(minLength: 4)

            Text("DATA PRICES")
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(primaryText)

            Spacer(minLength: 4)

            Button {
                Task { await model.load(token: token, forceRefresh: true) }
            } label: {
                Text("Refresh")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(accent)
            }
            .disabled(model.isLoading)
        }
        .frame(height: 42)
    }

    private var networkIDsList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Official network IDs")
                    .font(.system(size: 13))
                    .foregroundStyle(secondaryText)
                    .padding(.vertical, 4)

                networkIDCard("MTN", id: 1)
                networkIDCard("GLO", id: 2)
                networkIDCard("9MOBILE", id: 3)
                networkIDCard("AIRTEL", id: 4)
            }
            .padding(.bottom, 20)
        }
    }

    private func networkIDCard(_ name: String, id: Int) -> some View {
        HStack {
            Text(name)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(primaryText)
            Spacer()
            Text("\(id)")
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(accent)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 18)
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(isDarkMode ? 0.08 : 0.04), radius: 3, y: 1)
    }

    @ViewBuilder
    private var plansContent: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(networks, id: \.self) { network in
                        Button {
                            selectedNetwork = network
                        } label: {
                            Text(network)
                                .font(.system(size: 11, weight: selectedNetwork == network ? .bold : .medium))
                                .foregroundStyle(selectedNetwork == network ? accent : secondaryText)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 9)
                                .background(selectedNetwork == network ? accent.opacity(0.12) : .clear)
                                .clipShape(Capsule())
                        }
                    }
                }
            }

            if model.isLoading && model.packages.isEmpty {
                Spacer()
                ProgressView()
                    .tint(accent)
                Spacer()
            } else if !model.errorMessage.isEmpty && model.packages.isEmpty {
                Spacer()
                VStack(spacing: 12) {
                    Text(model.errorMessage)
                        .font(.system(size: 14))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(isDarkMode ? Color(red: 1, green: 0.7, blue: 0.66) : Color(red: 0.7, green: 0.15, blue: 0.12))
                    Button("Try again") {
                        Task { await model.load(token: token, forceRefresh: true) }
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(accent)
                }
                .frame(maxWidth: .infinity)
                Spacer()
            } else if filteredPackages.isEmpty {
                Spacer()
                Text("No packages available for this network.")
                    .font(.system(size: 14))
                    .foregroundStyle(secondaryText)
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredPackages) { item in
                            packageCard(item)
                        }
                    }
                    .padding(.bottom, 20)
                }
            }
        }
    }

    private func packageCard(_ item: PriceDataPackage) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(normalizedNetwork(item.network))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(primaryText)
                Spacer()
                Text("₦\(formattedPrice(item.price))")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(accent)
            }

            Text(item.packageName.isEmpty ? "\(item.dataSize) \(item.validity)".trimmingCharacters(in: .whitespaces) : item.packageName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(primaryText)

            Text("Plan ID: \(item.publicPlanId)")
                .font(.system(size: 12))
                .foregroundStyle(secondaryText)

            if !item.validity.isEmpty {
                Text("Validity: \(item.validity)")
                    .font(.system(size: 12))
                    .foregroundStyle(secondaryText)
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(isDarkMode ? 0.08 : 0.04), radius: 3, y: 1)
    }

    private func normalizedNetwork(_ value: String) -> String {
        let cleaned = value.uppercased()
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")
        if ["T29MOBILE", "9MOBILE", "9MOBIL"].contains(cleaned) { return "9MOBILE" }
        if cleaned.hasPrefix("MTN") { return "MTN" }
        if cleaned.hasPrefix("GLO") { return "GLO" }
        if cleaned.hasPrefix("AIRTEL") { return "AIRTEL" }
        return cleaned
    }

    private func formattedPrice(_ raw: String) -> String {
        guard let amount = Double(raw) else { return raw }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: amount)) ?? raw
    }
}
