import SwiftUI
import UIKit

struct DataReceiptView: View {
    let result: GDDataPurchaseResult?
    let package: GDDataPackage?
    let phone: String
    let date: Date
    let isDarkMode: Bool
    let onDone: () -> Void
    let onClose: () -> Void

    @State private var pulse = false
    @State private var showShare = false
    @State private var shareItems: [Any] = []

    private var status: String { (result?.status ?? "pending").lowercased() }
    private var statusTitle: String {
        switch status {
        case "successful": return "Purchase Successful"
        case "failed": return "Purchase Failed"
        default: return "Purchase Pending"
        }
    }
    private var statusColor: Color {
        switch status {
        case "successful": return Color(red: 0.10, green: 0.68, blue: 0.42)
        case "failed": return Color(red: 0.82, green: 0.20, blue: 0.20)
        default: return Color(red: 0.88, green: 0.58, blue: 0.12)
        }
    }
    private var titleColor: Color { isDarkMode ? .white : GDColor.ink }
    private var cardColor: Color { isDarkMode ? GDColor.darkCard : GDColor.cardWhite }

    private var shareText: String {
        """
        GRAMMAR DATA — DATA PURCHASE RECEIPT

        Status: \(statusTitle)
        Network: \(package?.network ?? "N/A")
        Data: \(package?.dataSize ?? "N/A")
        Package: \(package?.packageName ?? "N/A")
        Validity: \(package?.validity ?? "N/A")
        Phone: \(phone)
        Amount: ₦\(package?.price ?? "0")
        Reference: \(result?.reference ?? "Not provided")
        Date: \(date.formatted(date: .abbreviated, time: .standard))
        Message: \(result?.message ?? "")

        Thank you for using GRAMMAR DATA.
        """
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 17) {
                    ZStack {
                        Circle().fill(statusColor.opacity(0.12)).frame(width: 104, height: 104)
                        Circle().stroke(statusColor.opacity(0.25), lineWidth: 5).frame(width: 92, height: 92)
                        Image(systemName: status == "successful" ? "checkmark" : (status == "failed" ? "xmark" : "clock"))
                            .font(.system(size: 38, weight: .heavy))
                            .foregroundStyle(statusColor)
                            .scaleEffect(pulse ? 1.08 : 0.94)
                    }
                    .padding(.top, 8)
                    .onAppear {
                        withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) {
                            pulse = true
                        }
                    }

                    Text(statusTitle).font(.system(size: 22, weight: .heavy)).foregroundStyle(statusColor)
                    Text("GRAMMAR DATA").font(.system(size: 12, weight: .heavy)).tracking(2).foregroundStyle(GDColor.warmAmber)
                    Text("DATA PURCHASE RECEIPT").font(.system(size: 10, weight: .bold)).tracking(1.1).foregroundStyle(GDColor.muted)

                    VStack(spacing: 13) {
                        row("Status", statusTitle)
                        if let item = package {
                            row("Network", item.network)
                            row("Data", item.dataSize.isEmpty ? item.packageName : item.dataSize)
                            row("Package", item.packageName)
                            row("Validity", item.validity.isEmpty ? "N/A" : item.validity)
                            row("Phone Number", phone)
                            Divider()
                            HStack {
                                Text("Amount").font(.system(size: 14, weight: .bold)).foregroundStyle(titleColor)
                                Spacer()
                                Text("₦\(item.price)").font(.system(size: 19, weight: .heavy)).foregroundStyle(GDColor.deepTeal)
                            }
                        }
                        Divider()
                        row("Transaction Reference", result?.reference.isEmpty == false ? (result?.reference ?? "") : "Not provided")
                        row("Date", date.formatted(date: .abbreviated, time: .standard))
                        if let message = result?.message, !message.isEmpty {
                            Divider()
                            VStack(alignment: .leading, spacing: 5) {
                                Text("MESSAGE").font(.system(size: 9, weight: .heavy)).foregroundStyle(GDColor.muted)
                                Text(message).font(.system(size: 12, weight: .medium)).foregroundStyle(titleColor)
                                    .frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
                            }
                        }
                        Text("Thank you for using GRAMMAR DATA.")
                            .font(.system(size: 11, weight: .semibold)).foregroundStyle(GDColor.deepTeal)
                            .frame(maxWidth: .infinity).padding(.top, 5)
                    }
                    .padding(17).background(cardColor).clipShape(RoundedRectangle(cornerRadius: 18))

                    Menu {
                        ShareLink(item: shareText, subject: Text("GRAMMAR DATA Purchase Receipt")) {
                            Label("Share Receipt Text", systemImage: "square.and.arrow.up")
                        }
                        Button {
                            shareItems = [makeImage()]
                            showShare = true
                        } label: {
                            Label("Share Receipt as Image", systemImage: "photo")
                        }
                        Button {
                            shareItems = [makePDF()]
                            showShare = true
                        } label: {
                            Label("Share Receipt as PDF", systemImage: "doc.richtext")
                        }
                    } label: {
                        Label("SHARE RECEIPT", systemImage: "square.and.arrow.up")
                            .font(.system(size: 14, weight: .heavy)).foregroundStyle(GDColor.warmAmber)
                            .frame(maxWidth: .infinity).padding(15).background(GDColor.deepTeal)
                            .clipShape(RoundedRectangle(cornerRadius: 13))
                    }

                    Button(action: onDone) {
                        Text("DONE").font(.system(size: 14, weight: .heavy)).foregroundStyle(GDColor.deepTeal)
                            .frame(maxWidth: .infinity).padding(15).background(GDColor.warmAmber)
                            .clipShape(RoundedRectangle(cornerRadius: 13))
                    }
                }
                .padding(20)
            }
            .background((isDarkMode ? GDColor.darkPage : GDColor.pageLight).ignoresSafeArea())
            .navigationTitle("Transaction Receipt").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close", action: onClose).foregroundStyle(GDColor.deepTeal)
                }
            }
            .sheet(isPresented: $showShare) {
                ReceiptActivityShareSheet(items: shareItems)
            }
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(title).foregroundStyle(GDColor.muted)
            Spacer(minLength: 12)
            Text(value).fontWeight(.bold).foregroundStyle(titleColor).multilineTextAlignment(.trailing).textSelection(.enabled)
        }
        .font(.system(size: 12))
    }

    private func makeImage() -> UIImage {
        let size = CGSize(width: 1080, height: 1600)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            UIColor(red: 0.96, green: 0.98, blue: 0.97, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let title: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 48),
                .foregroundColor: UIColor(red: 0.09, green: 0.29, blue: 0.33, alpha: 1)
            ]
            let body: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 30),
                .foregroundColor: UIColor(red: 0.13, green: 0.22, blue: 0.24, alpha: 1)
            ]
            "GRAMMAR DATA\nDATA PURCHASE RECEIPT".draw(in: CGRect(x: 70, y: 70, width: 940, height: 150), withAttributes: title)
            shareText.draw(in: CGRect(x: 70, y: 260, width: 940, height: 1220), withAttributes: body)
        }
    }

    private func makePDF() -> Data {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842))
        return renderer.pdfData { context in
            context.beginPage()
            let title: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 22),
                .foregroundColor: UIColor(red: 0.09, green: 0.29, blue: 0.33, alpha: 1)
            ]
            let body: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12),
                .foregroundColor: UIColor.darkGray
            ]
            "GRAMMAR DATA\nDATA PURCHASE RECEIPT".draw(in: CGRect(x: 42, y: 42, width: 511, height: 80), withAttributes: title)
            shareText.draw(in: CGRect(x: 42, y: 145, width: 511, height: 650), withAttributes: body)
        }
    }
}

private struct ReceiptActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
