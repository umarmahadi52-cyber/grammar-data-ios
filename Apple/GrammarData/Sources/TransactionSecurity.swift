import Foundation
import CryptoKit
import LocalAuthentication
import Security

// MARK: - Transaction Security

enum TransactionSecurity {

    private static let baseURL =
        "https://api.grammardata.com.ng/"

    private static let keychainService =
        "com.mahadigrammar.grammardata.ios.transaction"

    private static let keychainAccount = "ios_biometric_key"

    // MARK: Status

    struct SecurityStatus {
        let authorizationMethod: String
        let biometricEnabled: Bool
        let hasPublicKey: Bool
        let keyID: String
    }

    // MARK: Read Security Status

    static func getStatus(token: String) async throws -> SecurityStatus {

        let response = try await post(
            endpoint: "transaction_security.php",
            token: token,
            body: [
                "platform": "ios",
                "action": "get"
            ]
        )

        return SecurityStatus(
            authorizationMethod:
                response["authorization_method"] as? String ?? "pin",
            biometricEnabled:
                response["biometric_enabled"] as? Bool ?? false,
            hasPublicKey:
                response["has_public_key"] as? Bool ?? false,
            keyID:
                response["key_id"] as? String ?? ""
        )
    }

    // MARK: Register Face ID Key

    static func enroll(token: String) async throws {

        let context = LAContext()

        guard context.canEvaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            error: nil
        ) else {
            throw SecurityError.biometricUnavailable
        }

        let access = try makeAccessControl()

        let privateKey = try SecureEnclave.P256.Signing.PrivateKey(
            accessControl: access,
            authenticationContext: context
        )

        let publicKeyDER = privateKey.publicKey.derRepresentation

        let publicKeyBase64 = publicKeyDER.base64EncodedString()

        let keyID = SHA256.hash(data: publicKeyDER)
            .map { String(format: "%02x", $0) }
            .joined()

        // Save the Secure Enclave key representation locally.
        try saveKey(privateKey.dataRepresentation)

        // Ask server for enrollment challenge.
        let begin = try await post(
            endpoint: "transaction_security.php",
            token: token,
            body: [
                "platform": "ios",
                "action": "begin_biometric_enrollment",
                "public_key": publicKeyBase64,
                "key_id": keyID
            ]
        )

        guard
            let challengeRef = begin["challenge_ref"] as? String,
            let challenge = begin["challenge"] as? String,
            let signedPayload = begin["signed_payload"] as? String
        else {
            throw SecurityError.invalidServerResponse
        }

        // Face ID approval and signing.
        try await authenticate(context: context)

        let signature = try sign(
            Data(signedPayload.utf8),
            privateKeyData: privateKey.dataRepresentation,
            context: context
        )

        // Complete server enrollment.
        _ = try await post(
            endpoint: "transaction_security.php",
            token: token,
            body: [
                "platform": "ios",
                "action": "complete_biometric_enrollment",
                "challenge_ref": challengeRef,
                "challenge": challenge,
                "key_id": keyID,
                "public_key": publicKeyBase64,
                "signature": signature.base64EncodedString()
            ]
        )
    }

    // MARK: Select PIN

    static func selectPIN(token: String) async throws {

        _ = try await post(
            endpoint: "transaction_security.php",
            token: token,
            body: [
                "platform": "ios",
                "action": "select_pin"
            ]
        )
    }

    // MARK: Select Face ID

    static func selectBiometric(token: String) async throws {

        _ = try await post(
            endpoint: "transaction_security.php",
            token: token,
            body: [
                "platform": "ios",
                "action": "select_biometric"
            ]
        )
    }

    // MARK: Disable Face ID

    static func disableBiometric(token: String) async throws {

        _ = try await post(
            endpoint: "transaction_security.php",
            token: token,
            body: [
                "platform": "ios",
                "action": "disable_biometric"
            ]
        )

        try deleteKey()
    }

    // MARK: Authorize Data Purchase

    static func authorizeDataPurchase(
        token: String,
        packageID: Int,
        phone: String,
        requestReference: String
    ) async throws -> [String: Any] {

        let context = LAContext()

        guard context.canEvaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            error: nil
        ) else {
            throw SecurityError.biometricUnavailable
        }

        // Request a transaction-specific challenge.
        let challengeResponse = try await post(
            endpoint: "transaction_auth_challenge.php",
            token: token,
            body: [
                "platform": "ios",
                "service_type": "data",
                "package_id": packageID,
                "phone": phone,
                "request_ref": requestReference
            ]
        )

        guard
            let challengeRef =
                challengeResponse["challenge_ref"] as? String,
            let challenge =
                challengeResponse["challenge"] as? String,
            let signedPayload =
                challengeResponse["signed_payload"] as? String
        else {
            throw SecurityError.invalidServerResponse
        }

        // Authenticate the user.
        try await authenticate(context: context)

        guard let keyData = loadKey() else {
            throw SecurityError.keyNotFound
        }

        let signature = try sign(
            Data(signedPayload.utf8),
            privateKeyData: keyData,
            context: context
        )

        return [
            "platform": "ios",
            "challenge_ref": challengeRef,
            "challenge": challenge,
            "transaction_signature":
                signature.base64EncodedString()
        ]
    }

    // MARK: Authorize Airtime Purchase

    static func authorizeAirtimePurchase(
        token: String,
        network: String,
        phone: String,
        amount: Int,
        requestReference: String
    ) async throws -> [String: Any] {

        let context = LAContext()

        guard context.canEvaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            error: nil
        ) else {
            throw SecurityError.biometricUnavailable
        }

        let apiNetwork = network.lowercased() == "t2" ? "9mobile" : network

        let challengeResponse = try await post(
            endpoint: "transaction_auth_challenge.php",
            token: token,
            body: [
                "platform": "ios",
                "service_type": "airtime",
                "network": apiNetwork,
                "phone": phone,
                "amount": amount,
                "request_ref": requestReference
            ]
        )

        guard
            let challengeRef = challengeResponse["challenge_ref"] as? String,
            let challenge = challengeResponse["challenge"] as? String,
            let signedPayload = challengeResponse["signed_payload"] as? String
        else {
            throw SecurityError.invalidServerResponse
        }

        try await authenticate(context: context)

        guard let keyData = loadKey() else {
            throw SecurityError.keyNotFound
        }

        let signature = try sign(
            Data(signedPayload.utf8),
            privateKeyData: keyData,
            context: context
        )

        return [
            "platform": "ios",
            "challenge_ref": challengeRef,
            "challenge": challenge,
            "transaction_signature": signature.base64EncodedString()
        ]
    }

    // MARK: Face ID Authentication

    private static func authenticate(
        context: LAContext
    ) async throws {

        try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<Void, Error>) in

            context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "Authorize your GRAMMAR DATA transaction."
            ) { success, error in

                if success {
                    continuation.resume()
                } else {
                    continuation.resume(
                        throwing: error ?? SecurityError.authenticationFailed
                    )
                }
            }
        }
    }

    // MARK: Secure Enclave Signing

    private static func sign(
        _ message: Data,
        privateKeyData: Data,
        context: LAContext
    ) throws -> Data {

        let privateKey =
            try SecureEnclave.P256.Signing.PrivateKey(
                dataRepresentation: privateKeyData,
                authenticationContext: context
            )

        let signature = try privateKey.signature(for: message)

        return signature.derRepresentation
    }

    // MARK: Key Access Control

    private static func makeAccessControl() throws -> SecAccessControl {

        var error: Unmanaged<CFError>?

        guard let access = SecAccessControlCreateWithFlags(
            kCFAllocatorDefault,
            kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            [.privateKeyUsage, .biometryCurrentSet],
            &error
        ) else {
            throw error?.takeRetainedValue()
                ?? SecurityError.keyCreationFailed
        }

        return access
    }

    // MARK: Keychain Storage

    private static func saveKey(_ data: Data) throws {

        try deleteKey()

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecAttrAccessible as String:
                kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            kSecValueData as String: data
        ]

        let result = SecItemAdd(
            query as CFDictionary,
            nil
        )

        guard result == errSecSuccess else {
            throw SecurityError.keyStorageFailed
        }
    }

    private static func loadKey() -> Data? {

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: CFTypeRef?

        let status = SecItemCopyMatching(
            query as CFDictionary,
            &result
        )

        guard status == errSecSuccess else {
            return nil
        }

        return result as? Data
    }

    private static func deleteKey() throws {

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]

        let status = SecItemDelete(query as CFDictionary)

        guard status == errSecSuccess ||
              status == errSecItemNotFound else {
            throw SecurityError.keyStorageFailed
        }
    }

    // MARK: API Request

    private static func post(
        endpoint: String,
        token: String,
        body: [String: Any]
    ) async throws -> [String: Any] {

        guard let url = URL(
            string: baseURL + endpoint
        ) else {
            throw SecurityError.invalidURL
        }

        var request = URLRequest(url: url)

        request.httpMethod = "POST"
        request.timeoutInterval = 30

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
            throw SecurityError.invalidServerResponse
        }

        let json = try JSONSerialization.jsonObject(
            with: data
        ) as? [String: Any] ?? [:]

        guard (200..<300).contains(http.statusCode),
              json["success"] as? Bool == true else {

            let message = json["message"] as? String
                ?? "Transaction security request failed."

            throw SecurityError.server(message)
        }

        return json
    }

    // MARK: Errors

    enum SecurityError: LocalizedError {

        case biometricUnavailable
        case authenticationFailed
        case invalidServerResponse
        case keyCreationFailed
        case keyStorageFailed
        case keyNotFound
        case invalidURL
        case server(String)

        var errorDescription: String? {

            switch self {

            case .biometricUnavailable:
                return "Face ID is not available on this device."

            case .authenticationFailed:
                return "Face ID authentication was not completed."

            case .invalidServerResponse:
                return "The server returned an invalid response."

            case .keyCreationFailed:
                return "Could not create a secure biometric key."

            case .keyStorageFailed:
                return "Could not save the secure biometric key."

            case .keyNotFound:
                return "Biometric key not found. Please register Face ID again."

            case .invalidURL:
                return "Invalid server address."

            case .server(let message):
                return message
            }
        }
    }
}
