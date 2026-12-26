import Foundation
import Security
import Combine

// MARK: - App State

@MainActor
final class AppState: ObservableObject {

    @Published var token: String?

    @Published var userName = "User"
    @Published var userPhone = ""
    @Published var userEmail = ""
    @Published var profileImageURL = ""

    @Published var balance = "0.00"

    @Published var accountName = ""
    @Published var accountNumber = ""
    @Published var bankName = ""
    @Published var accountStatus = ""

    init() {
        token = KeychainStore.load("api_token")

        userName = UserDefaults.standard.string(forKey: "user_name") ?? "User"
        userPhone = UserDefaults.standard.string(forKey: "user_phone") ?? ""
        userEmail = UserDefaults.standard.string(forKey: "user_email") ?? ""
        profileImageURL = UserDefaults.standard.string(forKey: "profile_image") ?? ""
    }

    // MARK: Save Session

    func saveSession(
        token: String,
        name: String?,
        phone: String?,
        email: String?,
        image: String?
    ) {
        self.token = token

        KeychainStore.save(token, for: "api_token")

        userName = name ?? "User"
        userPhone = phone ?? ""
        userEmail = email ?? ""
        profileImageURL = image ?? ""

        UserDefaults.standard.set(userName, forKey: "user_name")
        UserDefaults.standard.set(userPhone, forKey: "user_phone")
        UserDefaults.standard.set(userEmail, forKey: "user_email")
        UserDefaults.standard.set(profileImageURL, forKey: "profile_image")
    }

    // MARK: Logout

    func logout() {
        token = nil

        KeychainStore.delete("api_token")

        [
            "user_name",
            "user_phone",
            "user_email",
            "profile_image"
        ].forEach {
            UserDefaults.standard.removeObject(forKey: $0)
        }

        userName = "User"
        userPhone = ""
        userEmail = ""
        profileImageURL = ""

        balance = "0.00"
        accountName = ""
        accountNumber = ""
        bankName = ""
        accountStatus = ""
    }

    // MARK: Refresh Wallet

    func refreshWallet() async throws {

        guard let token else {
            throw APIError.noSession
        }

        guard let url = URL(
            string: "https://api.grammardata.com.ng/wallet.php"
        ) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)

        request.httpMethod = "GET"

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        request.setValue(
            "Bearer \(token)",
            forHTTPHeaderField: "Authorization"
        )

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw APIError.server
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
                json["message"] as? String ?? "Unable to load wallet."
            )
        }

        // Wallet balance
        if let walletBalance = json["balance"] {
            balance = String(describing: walletBalance)
        }

        // User name
        if let name = json["user_name"] as? String,
           !name.isEmpty {
            userName = name
            UserDefaults.standard.set(name, forKey: "user_name")
        }

        // Aspfiy Paga virtual account
        if let account = json["virtual_account"] as? [String: Any] {

            accountName = account["account_name"] as? String ?? ""
            accountNumber = account["account_number"] as? String ?? ""
            bankName = account["bank_name"] as? String ?? ""
            accountStatus = account["status"] as? String ?? ""

        } else {

            accountName = ""
            accountNumber = ""
            bankName = ""
            accountStatus = ""
        }
    }

    // MARK: Login

    func login(
        phone: String,
        password: String
    ) async throws {

        let body: [String: Any] = [
            "phone": Self.normalizePhone(phone),
            "password": password
        ]

        let response = try await APIClient.post(
            "https://api.grammardata.com.ng/login.php",
            body: body
        )

        guard response["success"] as? Bool == true else {
            throw APIError.message(
                response["message"] as? String ?? "Login failed."
            )
        }

        guard let token = response["token"] as? String,
              !token.isEmpty else {
            throw APIError.missingToken
        }

        let user = response["user"] as? [String: Any]

        saveSession(
            token: token,
            name: user?["full_name"] as? String,
            phone: user?["phone"] as? String,
            email: user?["email"] as? String,
            image: user?["profile_image"] as? String
        )
    }

    // MARK: Registration

    func register(
        fullName: String,
        phone: String,
        email: String,
        password: String,
        transactionPIN: String
    ) async throws {

        let normalizedPhone = Self.normalizePhone(phone)

        let body: [String: Any] = [
            "full_name": fullName,
            "phone": normalizedPhone,
            "email": email,
            "referral_code": "",
            "password": password,
            "transaction_pin": transactionPIN
        ]

        let response = try await APIClient.post(
            "https://api.grammardata.com.ng/register.php",
            body: body
        )

        guard response["success"] as? Bool == true else {
            throw APIError.message(
                response["message"] as? String ?? "Registration failed."
            )
        }

        // Registration API must return a token.
        guard let token = response["token"] as? String,
              !token.isEmpty else {
            throw APIError.missingToken
        }

        // Get newly registered user details.
        let user = response["user"] as? [String: Any]

        // Save session so RootView can open MainView automatically.
        saveSession(
            token: token,
            name: user?["full_name"] as? String ?? fullName,
            phone: user?["phone"] as? String ?? normalizedPhone,
            email: user?["email"] as? String ?? email,
            image: user?["profile_image"] as? String
        )

        // Load wallet and Paga account.
        // A wallet refresh failure does not cancel registration.
        try? await refreshWallet()
    }

    // MARK: Phone Number Normalization

    private static func normalizePhone(_ phone: String) -> String {

        let digits = phone.filter { $0.isNumber }

        if digits.hasPrefix("234"), digits.count >= 13 {
            return "0" + digits.dropFirst(3)
        }

        if digits.hasPrefix("0") {
            return digits
        }

        if digits.count == 10 {
            return "0" + digits
        }

        return digits
    }
}


// MARK: - API Errors

enum APIError: LocalizedError {

    case noSession
    case server
    case invalidURL
    case invalidResponse
    case missingToken
    case message(String)

    var errorDescription: String? {

        switch self {

        case .noSession:
            return "Please log in again."

        case .server:
            return "The server could not complete your request."

        case .invalidURL:
            return "Invalid server address."

        case .invalidResponse:
            return "The server returned an invalid response."

        case .missingToken:
            return "The server did not return a session token."

        case .message(let message):
            return message
        }
    }
}


// MARK: - API Client

enum APIClient {

    static func post(
        _ urlString: String,
        body: [String: Any]
    ) async throws -> [String: Any] {

        guard let url = URL(string: urlString) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)

        request.httpMethod = "POST"

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        request.httpBody = try JSONSerialization.data(
            withJSONObject: body
        )

        let (data, response) = try await URLSession.shared.data(
            for: request
        )

        guard let http = response as? HTTPURLResponse,
              200..<300 ~= http.statusCode else {
            throw APIError.server
        }

        guard let json = try JSONSerialization.jsonObject(
            with: data
        ) as? [String: Any] else {
            throw APIError.invalidResponse
        }

        return json
    }
}


// MARK: - Secure Keychain Storage

enum KeychainStore {

    @discardableResult
    static func save(_ value: String, for key: String) -> Bool {

        let data = Data(value.utf8)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]

        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String:
                kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let status = SecItemUpdate(
            query as CFDictionary,
            attributes as CFDictionary
        )

        if status == errSecItemNotFound {

            var newQuery = query
            newQuery.merge(attributes) { _, new in new }

            return SecItemAdd(newQuery as CFDictionary, nil) == errSecSuccess
        }

        return status == errSecSuccess
    }

    static func load(_ key: String) -> String? {

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?

        guard SecItemCopyMatching(
            query as CFDictionary,
            &item
        ) == errSecSuccess,
        let data = item as? Data else {
            return nil
        }

        return String(data: data, encoding: .utf8)
    }

    static func delete(_ key: String) {

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]

        SecItemDelete(query as CFDictionary)
    }
}
