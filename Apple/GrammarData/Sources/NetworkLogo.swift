import SwiftUI

struct NetworkLogoView: View {
    let network: String

    private var style: (title: String, background: Color, foreground: Color) {
        switch network.uppercased() {
        case "MTN":
            return ("MTN", Color(red: 1.0, green: 0.80, blue: 0.0), .black)
        case "AIRTEL":
            return ("airtel", Color(red: 0.88, green: 0.16, blue: 0.20), .white)
        case "GLO":
            return ("glo", Color(red: 0.0, green: 0.48, blue: 0.16), .white)
        default:
            return ("T2", Color(red: 0.96, green: 0.34, blue: 0.12), .white)
        }
    }

    var body: some View {
        Text(style.title)
            .font(.system(size: 10, weight: .heavy))
            .foregroundStyle(style.foreground)
            .frame(width: 38, height: 38)
            .background(style.background)
            .clipShape(Circle())
            .accessibilityLabel("\(network) network")
    }
}
