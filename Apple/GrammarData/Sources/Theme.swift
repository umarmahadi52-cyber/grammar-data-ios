import SwiftUI

enum GDColor {
    // Main brand colors
    static let deepTeal = Color(hex: "164B55")
    static let deepTealDark = Color(hex: "103B44")
    static let warmAmber = Color(hex: "F2AD55")

    // Light mode
    static let pageLight = Color(hex: "F4F7F5")
    static let cardWhite = Color(hex: "FFFFFF")
    static let ink = Color(hex: "183A40")
    static let muted = Color(hex: "7C8B8D")

    // Dark mode
    static let darkPage = Color(hex: "0D2025")
    static let darkCard = Color(hex: "18343B")

    // Compatibility names for existing screens
    static let forest = deepTeal
    static let darkGreen = ink
    static let page = pageLight
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(
            in: CharacterSet.alphanumerics.inverted
        )

        var value: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&value)

        let red = Double((value >> 16) & 0xff) / 255
        let green = Double((value >> 8) & 0xff) / 255
        let blue = Double(value & 0xff) / 255

        self.init(
            .sRGB,
            red: red,
            green: green,
            blue: blue,
            opacity: 1
        )
    }
}
