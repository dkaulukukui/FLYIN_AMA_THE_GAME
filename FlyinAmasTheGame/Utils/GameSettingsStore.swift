import Foundation

enum ControlOrientationMode: String, CaseIterable {
    case fixed
    case auto
    case adjustable

    var title: String {
        switch self {
        case .fixed:
            return "FIXED"
        case .auto:
            return "AUTO"
        case .adjustable:
            return "ADJUSTABLE"
        }
    }
}

enum ControlInputMode: String, CaseIterable {
    case gesture
    case buttons

    var title: String {
        switch self {
        case .gesture:
            return "GESTURES"
        case .buttons:
            return "BUTTONS"
        }
    }
}

struct GameSettings {
    var orientationMode: ControlOrientationMode
    var inputMode: ControlInputMode

    static let `default` = GameSettings(orientationMode: .auto, inputMode: .gesture)
}

enum GameSettingsStore {
    private static let orientationKey = "game_settings_orientation_mode"
    private static let inputModeKey = "game_settings_input_mode"

    static func load() -> GameSettings {
        let orientationMode = ControlOrientationMode(rawValue: UserDefaults.standard.string(forKey: orientationKey) ?? "") ?? .auto
        let inputMode = ControlInputMode(rawValue: UserDefaults.standard.string(forKey: inputModeKey) ?? "") ?? .gesture
        return GameSettings(orientationMode: orientationMode, inputMode: inputMode)
    }

    static func save(_ settings: GameSettings) {
        UserDefaults.standard.set(settings.orientationMode.rawValue, forKey: orientationKey)
        UserDefaults.standard.set(settings.inputMode.rawValue, forKey: inputModeKey)
    }

    static func updateOrientationMode(_ mode: ControlOrientationMode) {
        var settings = load()
        settings.orientationMode = mode
        save(settings)
    }

    static func updateInputMode(_ mode: ControlInputMode) {
        var settings = load()
        settings.inputMode = mode
        save(settings)
    }
}
