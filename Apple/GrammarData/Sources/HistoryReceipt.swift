import SwiftUI
import UIKit

// MARK: - History Receipt Model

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

    var receiptTitle: String {
        isAirtime ? "AIRTIME PURCHASE RECEIPT" : "DATA PURCHASE RECEIPT"
    }
}

// MARK: - History Receipt Screen

struct GDReceiptView: View {
    let details: GDReceiptDetails
    let isDarkMode: Bool
    let onDone: () -> Void
    let onClose: () -> Void

    @State private var showShare = false
    @State private var shareItems: [Any] = []

    private var normalizedStatus: String {
        details.status.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var statusTitle: String {
        switch normalizedStatus {
        case "successful": return "Successful"
        case "failed": return "Failed"
        default: return "Pending"
        }
    }

    private var statusColor: Color {
        switch normalizedStatus {
        case "successful": return Color(hex: "21865A")
        case "failed": return Color(hex: "D64B4B")
        default: return Color(hex: "D18A24")
        }
    }

    private var pageColor: Color {
        isDarkMode ? GDColor.darkPage : GDColor.pageLight
    }

    private var cardColor: Color {
        isDarkMode ? GDColor.darkCard : .white
    }

    private var textColor: Color {
        isDarkMode ? .white : GDColor.ink
    }

    private var receiptRows: [(String, String)] {
        var rows: [(String, String)] = [
            ("STATUS", statusTitle),
            ("NETWORK", details.network.isEmpty ? "—" : details.network),
            ("PHONE NUMBER", details.phone.isEmpty ? "—" : details.phone)
        ]

        if details.isAirtime {
            rows.append(("SERVICE", details.plan.isEmpty ? "Airtime" : details.plan))
        } else {
            rows.append(("DATA PLAN", details.plan.isEmpty ? "—" : details.plan))
            rows.append(("VALIDITY", details.validity.isEmpty ? "—" : details.validity))
        }

        rows += [
            ("AMOUNT", details.amount),
            ("REFERENCE", details.reference.isEmpty ? "—" : details.reference),
            ("DATE", details.date.isEmpty ? "—" : details.date)
        ]

        if !details.message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            rows.append(("MESSAGE", details.message))
        }
        return rows
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    receiptPreview

                    Menu {
                        Button {
                            shareItems = [makeReceiptImage()]
                            showShare = true
                        } label: {
                            Label("Share Receipt as Image", systemImage: "photo")
                        }

                        Button {
                            shareItems = [makeReceiptPDF()]
                            showShare = true
                        } label: {
                            Label("Share Receipt as PDF", systemImage: "doc.richtext")
                        }

                        ShareLink(
                            item: receiptText,
                            subject: Text("GRAMMAR DATA Transaction Receipt")
                        ) {
                            Label("Share Receipt as Text", systemImage: "text.alignleft")
                        }
                    } label: {
                        Label("SHARE RECEIPT", systemImage: "square.and.arrow.up")
                            .font(.system(size: 14, weight: .heavy))
                            .foregroundStyle(GDColor.warmAmber)
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .background(GDColor.deepTeal)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    Button(action: onDone) {
                        Text("DONE")
                            .font(.system(size: 14, weight: .heavy))
                            .foregroundStyle(GDColor.deepTeal)
                            .frame(maxWidth: .infinity)
                            .padding(15)
                            .background(GDColor.warmAmber)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding(18)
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
                GDReceiptShareSheet(items: shareItems)
            }
        }
    }

    private var receiptPreview: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(GDColor.deepTeal)
                        .frame(width: 88, height: 88)
                    Text("G")
                        .font(.system(size: 62, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                }
                .padding(.top, 25)

                Text("GRAMMAR DATA")
                    .font(.system(size: 23, weight: .heavy))
                    .tracking(0.5)
                    .foregroundStyle(GDColor.deepTeal)

                Text(details.isAirtime ? "AIRTIME PURCHASE RECEIPT" : "DATA PURCHASE RECEIPT")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(GDColor.muted)
                    .padding(.bottom, 24)
            }

            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(receiptRows.enumerated()), id: \.offset) { index, row in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(row.0)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(GDColor.muted)
                        Text(row.1)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(row.0 == "STATUS" ? statusColor : textColor)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 12)

                    if index == 0 {
                        Divider()
                    }
                }
            }
            .padding(.horizontal, 24)

            Text("Thank you for using GRAMMAR DATA.")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(GDColor.deepTeal)
                .padding(.top, 18)
                .padding(.bottom, 28)
        }
        .frame(maxWidth: .infinity)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .stroke(GDColor.deepTeal, lineWidth: 5)
                .padding(5)
        }
    }

    private var receiptText: String {
        (["GRAMMAR DATA", details.isAirtime ? "AIRTIME PURCHASE RECEIPT" : "DATA PURCHASE RECEIPT", ""] +
         receiptRows.map { "\($0.0): \($0.1)" } +
         ["", "Thank you for using GRAMMAR DATA."]).joined(separator: "\n")
    }

    // Image and PDF are rendered from the same receipt layout so both match.
    private func makeReceiptImage() -> UIImage {
        let size = CGSize(width: 1080, height: 1600)
        let renderer = UIGraphicsImageRenderer(size: size)

        return renderer.image { context in
            let cg = context.cgContext
            UIColor(red: 0.97, green: 0.98, blue: 0.97, alpha: 1).setFill()
            cg.fill(CGRect(origin: .zero, size: size))

            let border = UIColor(red: 0.09, green: 0.29, blue: 0.33, alpha: 1)
            let gold = UIColor(red: 0.95, green: 0.68, blue: 0.33, alpha: 1)
            let ink = UIColor(red: 0.09, green: 0.22, blue: 0.24, alpha: 1)
            let muted = UIColor(red: 0.46, green: 0.54, blue: 0.54, alpha: 1)

            let outer = CGRect(x: 35, y: 35, width: 1010, height: 1530)
            let path = UIBezierPath(roundedRect: outer, cornerRadius: 48)
            border.setStroke()
            path.lineWidth = 14
            path.stroke()

            let logoRect = CGRect(x: 435, y: 95, width: 210, height: 210)
            UIBezierPath(roundedRect: logoRect, cornerRadius: 52).apply {
                border.setFill()
                $0.fill()
            }
            drawText("G", in: CGRect(x: 435, y: 108, width: 210, height: 175),
                     font: .systemFont(ofSize: 150, weight: .black), color: .white, alignment: .center)

            drawText("GRAMMAR DATA", in: CGRect(x: 90, y: 325, width: 900, height: 65),
                     font: .systemFont(ofSize: 48, weight: .heavy), color: border, alignment: .center)
            drawText(details.isAirtime ? "AIRTIME PURCHASE RECEIPT" : "DATA PURCHASE RECEIPT",
                     in: CGRect(x: 90, y: 395, width: 900, height: 42),
                     font: .systemFont(ofSize: 27, weight: .medium), color: muted, alignment: .center)

            var y: CGFloat = 500
            for (index, row) in receiptRows.enumerated() {
                drawText(row.0, in: CGRect(x: 115, y: y, width: 850, height: 28),
                         font: .systemFont(ofSize: 20, weight: .bold), color: muted)
                y += 36
                let valueColor = row.0 == "STATUS" ? statusUIColor : ink
                let valueHeight = textHeight(row.1, width: 850, font: .systemFont(ofSize: 29, weight: .semibold))
                drawText(row.1, in: CGRect(x: 115, y: y, width: 850, height: max(40, valueHeight)),
                         font: .systemFont(ofSize: 29, weight: .semibold), color: valueColor)
                y += max(60, valueHeight + 20)

                if index == 0 {
                    cg.setStrokeColor(UIColor.systemGray4.cgColor)
                    cg.setLineWidth(2)
                    cg.move(to: CGPoint(x: 115, y: y - 8))
                    cg.addLine(to: CGPoint(x: 965, y: y - 8))
                    cg.strokePath()
                    y += 8
                }
            }

            // Gold accent at the foot of the receipt.
            cg.setFillColor(gold.cgColor)
            cg.fill(CGRect(x: 115, y: 1480, width: 850, height: 7))
            drawText("Thank you for using GRAMMAR DATA.",
                     in: CGRect(x: 115, y: 1430, width: 850, height: 35),
                     font: .systemFont(ofSize: 22, weight: .semibold), color: ink, alignment: .center)
        }
    }

    private var statusUIColor: UIColor {
        switch normalizedStatus {
        case "successful": return UIColor(red: 0.13, green: 0.52, blue: 0.35, alpha: 1)
        case "failed": return UIColor(red: 0.82, green: 0.20, blue: 0.20, alpha: 1)
        default: return UIColor(red: 0.82, green: 0.52, blue: 0.12, alpha: 1)
        }
    }

    private func makeReceiptPDF() -> URL {
        let image = makeReceiptImage()
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("GrammarData-History-Receipt-\(UUID().uuidString).pdf")
        let bounds = CGRect(x: 0, y: 0, width: 540, height: 800)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        let data = renderer.pdfData { context in
            context.beginPage()
            image.draw(in: bounds)
        }
        try? data.write(to: url, options: .atomic)
        return url
    }

    private func drawText(
        _ text: String,
        in rect: CGRect,
        font: UIFont,
        color: UIColor,
        alignment: NSTextAlignment = .left
    ) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        paragraph.lineBreakMode = .byWordWrapping
        (text as NSString).draw(
            in: rect,
            withAttributes: [
                .font: font,
                .foregroundColor: color,
                .paragraphStyle: paragraph
            ]
        )
    }

    private func textHeight(_ text: String, width: CGFloat, font: UIFont) -> CGFloat {
        let rect = (text as NSString).boundingRect(
            with: CGSize(width: width, height: 1000),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font],
            context: nil
        )
        return ceil(rect.height)
    }
}

private struct GDReceiptShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

private extension UIBezierPath {
    func apply(_ body: (UIBezierPath) -> Void) {
        body(self)
    }
}
