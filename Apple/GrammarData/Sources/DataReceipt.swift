import SwiftUI
import UIKit

struct GDReceiptDetails {
    let serviceType: String
    let status: String
    let network: String
    let phone: String
    let plan: String
    let validity: String
    let amount: String
    let reference: String
    let date: String
    let message: String

    var isAirtime: Bool {
        serviceType.localizedCaseInsensitiveContains("airtime")
    }

    var title: String {
        isAirtime ? "AIRTIME PURCHASE RECEIPT" : "DATA PURCHASE RECEIPT"
    }

    var planLabel: String {
        isAirtime ? "AIRTIME PLAN" : "DATA PLAN"
    }

    var statusTitle: String {
        switch status.lowercased() {
        case "successful", "success", "completed":
            return "Successful"
        case "failed", "error":
            return "Failed"
        default:
            return "Pending"
        }
    }

    var statusColor: Color {
        switch statusTitle {
        case "Successful": return Color(hex: "21865A")
        case "Failed": return Color(hex: "D64B4B")
        default: return Color(hex: "D18A24")
        }
    }
}

struct DataReceiptView: View {
    let result: GDDataPurchaseResult?
    let package: GDDataPackage?
    let phone: String
    let date: Date
    let isDarkMode: Bool
    let onDone: () -> Void
    let onClose: () -> Void

    private var receipt: GDReceiptDetails {
        let planParts = [package?.dataSize, package?.packageName]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
        let amount = package?.price ?? "0"
        let network = package?.network ?? ""
        let validity = package?.validity ?? ""
        let reference = result?.reference ?? ""

        return GDReceiptDetails(
            serviceType: "data",
            status: result?.status ?? "pending",
            network: network.isEmpty ? "—" : network,
            phone: phone.isEmpty ? "—" : phone,
            plan: planParts.isEmpty ? "—" : planParts.joined(separator: " • "),
            validity: validity.isEmpty ? "—" : validity,
            amount: amount.hasPrefix("₦") ? amount : "₦\(amount)",
            reference: reference.isEmpty ? "—" : reference,
            date: date.formatted(date: .numeric, time: .standard),
            message: result?.message ?? ""
        )
    }

    var body: some View {
        GDReceiptView(
            details: receipt,
            isDarkMode: isDarkMode,
            onDone: onDone,
            onClose: onClose
        )
    }
}

struct GDReceiptView: View {
    let details: GDReceiptDetails
    let isDarkMode: Bool
    let onDone: () -> Void
    let onClose: () -> Void

    @State private var showShare = false
    @State private var shareItems: [Any] = []
    @State private var shareError = ""

    private var pageColor: Color {
        isDarkMode ? GDColor.darkPage : GDColor.pageLight
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    receiptCard

                    HStack(spacing: 10) {
                        shareButton("Share Image", icon: "photo") {
                            shareReceipt(asPDF: false)
                        }
                        shareButton("Share PDF", icon: "doc.richtext") {
                            shareReceipt(asPDF: true)
                        }
                    }

                    if !shareError.isEmpty {
                        Text(shareError)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                    }

                    Button(action: onDone) {
                        Text("DONE")
                            .font(.system(size: 14, weight: .heavy))
                            .foregroundStyle(GDColor.deepTeal)
                            .frame(maxWidth: .infinity)
                            .padding(15)
                            .background(GDColor.warmAmber)
                            .clipShape(RoundedRectangle(cornerRadius: 13))
                    }
                }
                .padding(16)
            }
            .background(pageColor.ignoresSafeArea())
            .navigationTitle("Transaction Receipt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close", action: onClose)
                        .foregroundStyle(GDColor.deepTeal)
                }
            }
            .sheet(isPresented: $showShare) {
                ReceiptActivityShareSheet(items: shareItems)
            }
        }
    }

    private var receiptCard: some View {
        VStack(spacing: 8) {
            GDReceiptLogoView()
                .padding(.top, 14)

            Text("GRAMMAR DATA")
                .font(.system(size: 22, weight: .heavy))
                .tracking(0.7)
                .foregroundStyle(GDColor.ink)

            Text(details.title)
                .font(.system(size: 12, weight: .semibold))
                .tracking(0.7)
                .foregroundStyle(GDColor.muted)
                .padding(.bottom, 18)

            VStack(alignment: .leading, spacing: 16) {
                receiptField("STATUS", details.statusTitle, valueColor: details.statusColor)
                Divider()
                receiptField("NETWORK", details.network)
                receiptField("PHONE NUMBER", details.phone)
                receiptField(details.planLabel, details.plan)
                receiptField("VALIDITY", details.validity)
                receiptField("AMOUNT", details.amount)
                receiptField("REFERENCE", details.reference)
                receiptField("DATE", details.date)

                if !details.message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    receiptField("MESSAGE", details.message)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 22)
            .padding(.vertical, 10)

            Text("Thank you for using GRAMMAR DATA.")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(GDColor.ink)
                .padding(.top, 12)
                .padding(.bottom, 14)

            Rectangle()
                .fill(GDColor.warmAmber)
                .frame(height: 4)
                .padding(.horizontal, 22)
                .padding(.bottom, 14)
        }
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .stroke(GDColor.deepTeal, lineWidth: 5)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private func receiptField(
        _ label: String,
        _ value: String,
        valueColor: Color = GDColor.ink
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 10, weight: .heavy))
                .tracking(0.5)
                .foregroundStyle(GDColor.muted)
            Text(value.isEmpty ? "—" : value)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(valueColor)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
        }
    }

    private func shareButton(
        _ title: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 12, weight: .bold))
                .frame(maxWidth: .infinity)
                .padding(13)
                .background(GDColor.deepTeal)
                .foregroundStyle(GDColor.warmAmber)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func shareReceipt(asPDF: Bool) {
        let image = GDReceiptImageRenderer.image(for: details)

        if asPDF {
            let fileName = details.isAirtime
                ? "GrammarData-Airtime-Receipt.pdf"
                : "GrammarData-Data-Receipt.pdf"
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(fileName)

            do {
                try GDReceiptImageRenderer.pdf(from: image).write(to: url, options: .atomic)
                shareItems = [url]
            } catch {
                shareError = "Could not prepare the receipt PDF: \(error.localizedDescription)"
                return
            }
        } else {
            shareItems = [image]
        }

        shareError = ""
        showShare = true
    }
}

private struct GDReceiptLogoView: View {
    var body: some View {
        VStack(spacing: -2) {
            Text("G")
                .font(.custom("Georgia-Bold", size: 48))
                .foregroundStyle(.white)
            Text("DATA")
                .font(.system(size: 9, weight: .heavy))
                .tracking(0.8)
                .foregroundStyle(.white)
        }
        .frame(width: 82, height: 82)
        .background(GDColor.deepTeal)
        .clipShape(RoundedRectangle(cornerRadius: 21))
        .accessibilityLabel("GRAMMAR DATA logo")
    }
}

private enum GDReceiptImageRenderer {
    private static let teal = UIColor(red: 0.09, green: 0.29, blue: 0.33, alpha: 1)
    private static let amber = UIColor(red: 0.95, green: 0.68, blue: 0.33, alpha: 1)
    private static let muted = UIColor(red: 0.48, green: 0.55, blue: 0.56, alpha: 1)
    private static let ink = UIColor(red: 0.09, green: 0.23, blue: 0.25, alpha: 1)

    static func image(for receipt: GDReceiptDetails) -> UIImage {
        var fields = [
            ("STATUS", receipt.statusTitle),
            ("NETWORK", receipt.network),
            ("PHONE NUMBER", receipt.phone),
            (receipt.planLabel, receipt.plan),
            ("VALIDITY", receipt.validity),
            ("AMOUNT", receipt.amount),
            ("REFERENCE", receipt.reference),
            ("DATE", receipt.date)
        ]
        let message = receipt.message.trimmingCharacters(in: .whitespacesAndNewlines)
        if !message.isEmpty {
            fields.append(("MESSAGE", message))
        }

        let width: CGFloat = 900
        let contentX: CGFloat = 68
        let contentWidth = width - contentX * 2
        let labelFont = UIFont.systemFont(ofSize: 18, weight: .bold)
        let valueFont = UIFont.systemFont(ofSize: 27, weight: .semibold)
        var measuredHeight: CGFloat = 420

        for field in fields {
            measuredHeight += textHeight(field.0, width: contentWidth, font: labelFont)
            measuredHeight += 9
            measuredHeight += textHeight(field.1, width: contentWidth, font: valueFont)
            measuredHeight += 24
        }

        let height = max(1360, measuredHeight + 140)
        let size = CGSize(width: width, height: height)
        let renderer = UIGraphicsImageRenderer(size: size)

        return renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))

            let logoRect = CGRect(x: (width - 176) / 2, y: 58, width: 176, height: 176)
            teal.setFill()
            UIBezierPath(roundedRect: logoRect, cornerRadius: 38).fill()
            _ = drawText(
                "G",
                x: logoRect.minX,
                y: logoRect.minY + 8,
                width: logoRect.width,
                font: UIFont(name: "Georgia-Bold", size: 112) ?? .boldSystemFont(ofSize: 112),
                color: .white,
                alignment: .center
            )
            _ = drawText(
                "DATA",
                x: logoRect.minX,
                y: logoRect.minY + 137,
                width: logoRect.width,
                font: .systemFont(ofSize: 16, weight: .heavy),
                color: .white,
                alignment: .center
            )

            _ = drawText(
                "GRAMMAR DATA",
                x: 45,
                y: 265,
                width: width - 90,
                font: .boldSystemFont(ofSize: 39),
                color: teal,
                alignment: .center
            )
            _ = drawText(
                receipt.title,
                x: 45,
                y: 324,
                width: width - 90,
                font: .systemFont(ofSize: 22, weight: .medium),
                color: muted,
                alignment: .center
            )

            var y: CGFloat = 410
            for (index, field) in fields.enumerated() {
                let labelHeight = drawText(
                    field.0,
                    x: contentX,
                    y: y,
                    width: contentWidth,
                    font: labelFont,
                    color: muted
                )
                y += labelHeight + 8
                let valueHeight = drawText(
                    field.1,
                    x: contentX,
                    y: y,
                    width: contentWidth,
                    font: valueFont,
                    color: field.0 == "STATUS" ? receiptStatusUIColor(receipt.statusTitle) : ink
                )
                y += valueHeight + 24

                if index == 0 {
                    let divider = UIBezierPath()
                    divider.move(to: CGPoint(x: contentX, y: y - 10))
                    divider.addLine(to: CGPoint(x: width - contentX, y: y - 10))
                    UIColor(red: 0.86, green: 0.88, blue: 0.87, alpha: 1).setStroke()
                    divider.lineWidth = 1
                    divider.stroke()
                    y += 12
                }
            }

            _ = drawText(
                "Thank you for using GRAMMAR DATA.",
                x: contentX,
                y: height - 108,
                width: contentWidth,
                font: .systemFont(ofSize: 18, weight: .semibold),
                color: teal,
                alignment: .center
            )

            let border = UIBezierPath(
                roundedRect: CGRect(x: 22, y: 22, width: width - 44, height: height - 44),
                cornerRadius: 34
            )
            teal.setStroke()
            border.lineWidth = 12
            border.stroke()

            let accent = UIBezierPath()
            accent.move(to: CGPoint(x: 82, y: height - 50))
            accent.addLine(to: CGPoint(x: width - 82, y: height - 50))
            amber.setStroke()
            accent.lineWidth = 6
            accent.stroke()
        }
    }

    static func pdf(from image: UIImage) -> Data {
        let pageWidth: CGFloat = 595
        let pageHeight = image.size.height * pageWidth / image.size.width
        let page = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        let renderer = UIGraphicsPDFRenderer(bounds: page)
        return renderer.pdfData { context in
            context.beginPage()
            image.draw(in: page)
        }
    }

    private static func receiptStatusUIColor(_ status: String) -> UIColor {
        switch status {
        case "Successful": return UIColor(red: 0.13, green: 0.53, blue: 0.35, alpha: 1)
        case "Failed": return UIColor(red: 0.84, green: 0.29, blue: 0.29, alpha: 1)
        default: return UIColor(red: 0.82, green: 0.54, blue: 0.14, alpha: 1)
        }
    }

    private static func textHeight(_ text: String, width: CGFloat, font: UIFont) -> CGFloat {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .paragraphStyle: paragraphStyle(.left)
        ]
        let bounds = NSAttributedString(string: text, attributes: attributes)
            .boundingRect(
                with: CGSize(width: width, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                context: nil
            )
        return max(font.lineHeight, ceil(bounds.height))
    }

    @discardableResult
    private static func drawText(
        _ text: String,
        x: CGFloat,
        y: CGFloat,
        width: CGFloat,
        font: UIFont,
        color: UIColor,
        alignment: NSTextAlignment = .left
    ) -> CGFloat {
        let style = paragraphStyle(alignment)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: style
        ]
        let attributedText = NSAttributedString(string: text, attributes: attributes)
        let bounds = attributedText.boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            context: nil
        )
        let height = max(font.lineHeight, ceil(bounds.height))
        attributedText.draw(in: CGRect(x: x, y: y, width: width, height: height))
        return height
    }

    private static func paragraphStyle(_ alignment: NSTextAlignment) -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.alignment = alignment
        style.lineBreakMode = .byWordWrapping
        return style
    }
}

private struct ReceiptActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
