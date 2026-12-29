import Foundation

enum ProfileAPIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case message(String)
    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid server URL."
        case .invalidResponse: return "The server returned an invalid response."
        case .message(let text): return text
        }
    }
}

private enum ProfileHTTP {
    static func post(_ endpoint: String, token: String, body: [String: Any]) async throws -> [String: Any] {
        guard let url = URL(string: "https://api.grammardata.com.ng/\(endpoint)") else {
            throw ProfileAPIError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 25
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw ProfileAPIError.invalidResponse }
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        guard 200..<300 ~= http.statusCode else {
            throw ProfileAPIError.message(json["message"] as? String ?? "Request failed (HTTP \(http.statusCode)).")
        }
        guard json["success"] as? Bool == true else {
            throw ProfileAPIError.message(json["message"] as? String ?? "The server rejected the request.")
        }
        return json
    }
}

enum ProfileAPI {
    static func upload(data: Data, token: String) async throws -> String {
        guard !data.isEmpty, data.count <= 5 * 1024 * 1024 else {
            throw ProfileAPIError.message("Choose an image smaller than 5 MB.")
        }
        guard let url = URL(string: "https://api.grammardata.com.ng/upload_profile_image.php") else {
            throw ProfileAPIError.invalidURL
        }
        let boundary = "GrammarData-\(UUID().uuidString)"
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 35
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"profile_image\"; filename=\"profile.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(data)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body
        let (responseData, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw ProfileAPIError.invalidResponse }
        let json = (try? JSONSerialization.jsonObject(with: responseData)) as? [String: Any] ?? [:]
        guard 200..<300 ~= http.statusCode, json["success"] as? Bool == true,
              let imageURL = json["profile_image"] as? String, !imageURL.isEmpty else {
            throw ProfileAPIError.message(json["message"] as? String ?? "Profile image upload failed.")
        }
        return imageURL
    }
}

enum AccountSecurityClient {
    static func changePassword(token: String, current: String, new: String) async throws -> String {
        let json = try await ProfileHTTP.post("account_security.php", token: token, body: [
            "action": "change_password", "current_password": current, "new_password": new
        ])
        return json["message"] as? String ?? "Password changed."
    }

    static func deleteAccount(token: String, password: String) async throws -> String {
        let json = try await ProfileHTTP.post("account_security.php", token: token, body: [
            "action": "delete_account", "password": password
        ])
        return json["message"] as? String ?? "Account deleted."
    }
}

enum TransactionSecurityClient {
    static func changePIN(token: String, current: String, new: String) async throws -> String {
        let json = try await ProfileHTTP.post("transaction_security.php", token: token, body: [
            "action": "change_pin", "current_pin": current, "new_pin": new
        ])
        return json["message"] as? String ?? "Transaction PIN changed."
    }
}

enum VendorApiClient {
    struct Credentials { let key: String; let secret: String }
    struct RequestResult { let status: String; let message: String }

    static func status(token: String) async throws -> String {
        let json = try await ProfileHTTP.post("vendor_request.php", token: token, body: ["action": "get"])
        if json["is_vendor"] as? Bool == true { return "vendor" }
        if let request = json["request"] as? [String: Any] {
            return (request["status"] as? String ?? "none").lowercased()
        }
        return "none"
    }

    static func request(token: String) async throws -> RequestResult {
        let json = try await ProfileHTTP.post("vendor_request.php", token: token, body: [
            "request_note": "I would like to become a GRAMMAR DATA Vendor."
        ])
        return RequestResult(status: (json["status"] as? String ?? "pending").lowercased(),
                             message: json["message"] as? String ?? "Vendor request submitted.")
    }

    static func credentials(token: String) async throws -> Credentials {
        let json = try await ProfileHTTP.post("vendor_credentials.php", token: token, body: [:])
        guard let key = json["api_key"] as? String, !key.isEmpty,
              let secret = json["api_secret"] as? String, !secret.isEmpty else {
            throw ProfileAPIError.message("Vendor credentials were not returned.")
        }
        return Credentials(key: key, secret: secret)
    }
}
