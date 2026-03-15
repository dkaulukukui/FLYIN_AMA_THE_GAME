import Foundation
import AudioToolbox

final class AudioManager {
    static let shared = AudioManager()
    private init() {}

    func playStroke(_ stroke: StrokeType) {
        switch stroke {
        case .regular:
            AudioServicesPlaySystemSound(1104)
        case .poke:
            AudioServicesPlaySystemSound(1117)
        case .jStroke:
            AudioServicesPlaySystemSound(1105)
        }
    }

    func playBonk() {
        AudioServicesPlaySystemSound(1053)
    }

    func playStartBeep() {
        AudioServicesPlaySystemSound(1110)
    }
}
