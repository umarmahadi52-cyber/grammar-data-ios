import SwiftUI
import UIKit

struct VendorApiDocumentationView: View {
    @Environment(\.dismiss) private var dismiss
    private let base = "https://api.grammardata.com.ng/api/"
    private let endpoints: [(String, String, String)] = [
        ("GET", "/data/", "Get available data packages"),
        ("POST", "/data/purchase/", "Purchase a data bundle"),
        ("GET", "/data/{id}/", "Check order status"),
        ("GET", "/wallet/balance/", "Get vendor wallet balance"),
        ("POST", "/airtime/purchase/", "Purchase airtime")
    ]

    var body: some View {
        NavigationStack {
            List {
                Section("Base URL") {
                    Text(base).font(.system(.footnote, design: .monospaced))
                    copyButton(base)
                }
                Section("Authentication") {
                    Text("Send your Vendor API Key in the request header:")
                    code("Token: Token YOUR_GRAMMAR_DATA_API_KEY")
                    copyButton("Token: Token YOUR_GRAMMAR_DATA_API_KEY")
                    Text("Legacy HMAC headers may also be supported by the API.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Endpoints") {
                    ForEach(endpoints.indices, id: \.self) { index in
                        let item = endpoints[index]
                        VStack(alignment: .leading, spacing: 7) {
                            HStack {
                                Text(item.0).font(.caption.bold()).foregroundStyle(.white)
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(GDColor.deepTeal).clipShape(Capsule())
                                Text(item.1).font(.system(.subheadline, design: .monospaced))
                            }
                            Text(item.2).font(.footnote).foregroundStyle(.secondary)
                            copyButton(base + item.1.trimmingCharacters(in: CharacterSet(charactersIn: "/")))
                        }.padding(.vertical, 4)
                    }
                }
                Section("Data Purchase Parameters") {
                    code("""
                    {
                      "network": 1,
                      "mobile_number": "08012345678",
                      "plan": 123,
                      "Ported_number": false,
                      "customer_ref": "YOUR_UNIQUE_REFERENCE"
                    }
                    """)
                    copyButton("""
                    {"network":1,"mobile_number":"08012345678","plan":123,"Ported_number":false,"customer_ref":"YOUR_UNIQUE_REFERENCE"}
                    """)
                    Text("Network IDs: 1 MTN, 2 GLO, 3 9MOBILE, 4 AIRTEL. Plan is the public three-digit Plan ID (100–999).")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Airtime Purchase Parameters") {
                    code("""
                    {
                      "network": 1,
                      "phone": "08012345678",
                      "amount": 100,
                      "request_ref": "YOUR_UNIQUE_REFERENCE"
                    }
                    """)
                    Text("Amount range: ₦50–₦50,000. Use a unique request reference.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Security") {
                    Label("Keep your API Key and Secret on a secure server.", systemImage: "lock.shield")
                    Label("Never expose credentials in mobile apps or browser JavaScript.", systemImage: "exclamationmark.shield")
                    Label("Use HTTPS and store order references for status checks.", systemImage: "checkmark.shield")
                    Text("Do not submit a second purchase with a new reference while the first request is still pending.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Vendor API Documentation")
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Done") { dismiss() } } }
        }
    }

    private func code(_ value: String) -> some View {
        Text(value).font(.system(.footnote, design: .monospaced))
            .textSelection(.enabled).padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.gray.opacity(0.10)).clipShape(RoundedRectangle(cornerRadius: 9))
    }

    private func copyButton(_ value: String) -> some View {
        Button {
            UIPasteboard.general.string = value
        } label: {
            Label("Copy", systemImage: "doc.on.doc").font(.caption)
        }
    }
}
