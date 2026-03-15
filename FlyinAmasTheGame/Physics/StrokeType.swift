import CoreGraphics

enum CanoeSide: String {
    case left = "L"
    case right = "R"
}

enum StrokeType: String, CaseIterable {
    case regular = "Regular"
    case poke = "Poke"
    case jStroke = "J-Stroke"

    var forwardThrust: CGFloat {
        switch self {
        case .regular: return 1.0
        case .poke: return 0.0
        case .jStroke: return 0.4
        }
    }

    var baseTorque: CGFloat {
        switch self {
        case .regular: return 0.15
        case .poke: return 0.6
        case .jStroke: return 0.3
        }
    }

    var cooldown: TimeInterval {
        switch self {
        case .regular: return 0.6
        case .poke: return 1.0
        case .jStroke: return 0.8
        }
    }

    var speedMultiplierOnActivation: CGFloat {
        switch self {
        case .regular: return 1.0
        case .poke: return 0.85
        case .jStroke: return 0.93
        }
    }

    func signedTorque(for side: CanoeSide) -> CGFloat {
        switch (self, side) {
        case (.regular, .left): return -baseTorque
        case (.regular, .right): return baseTorque
        case (.poke, .left): return baseTorque
        case (.poke, .right): return -baseTorque
        case (.jStroke, .left): return -baseTorque
        case (.jStroke, .right): return baseTorque
        }
    }
}

struct StrokeInput {
    let type: StrokeType
    let side: CanoeSide
    let timestamp: TimeInterval
}
