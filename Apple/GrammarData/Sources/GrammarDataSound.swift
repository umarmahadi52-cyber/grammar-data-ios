import UIKit
import AudioToolbox

enum GrammarDataSound {
    static func playPurchaseFeedback(for status: String) {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        switch status.lowercased() {
        case "successful":
            generator.notificationOccurred(.success)
            AudioServicesPlaySystemSound(1001)
        case "failed":
            generator.notificationOccurred(.error)
            AudioServicesPlaySystemSound(1006)
        default:
            generator.notificationOccurred(.warning)
        }
    }
}
