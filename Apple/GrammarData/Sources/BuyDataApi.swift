import Foundation

struct GDDataPackage: Identifiable {
    let id: Int
    let network: String
    let packageName: String
    let dataSize: String
    let validity: String
    let price: String
    let networkId: Int
    let publicPlanId: String

    var numericPrice: Double {
        Double(price.replacingOccurrences(of: ",", with: "")) ?? 0
    }
}

struct GDDataPurchaseResult {
    let status: String
    let message: String
    let reference: String
}

enum BuyDataApi {
    static func loadPackages(token: String) async throws -> [GDDataPackage] {
        guard let url = URL(string: "https://api.grammardata.com.ng/data_packages.php") else {
            throw APIError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, 200..<300 ~= http.statusCode else {
            throw APIError.server
        }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw APIError.invalidResponse
        }
        guard json["success"] as? Bool == true else {
            throw APIError.message(json["message"] as? String ?? "Unable to load data plans.")
        }
        let rows = json["packages"] as? [[String: Any]] ?? []
        return rows.compactMap { item in
            guard let id = (item["id"] as? NSNumber)?.intValue else { return nil }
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
    }
}
