import Foundation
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
        case .regular: return 0.05
        case .poke: return 0.02
        case .jStroke: return 0.03
        }
    }

    var baseTorque: CGFloat {
        switch self {
        case .regular: return 0.06
        case .poke: return 0.42
        case .jStroke: return 0.10
        }
    }

    var cooldown: TimeInterval {
        switch self {
        case .regular: return 0.30
        case .poke: return 0.16
        case .jStroke: return 0.40
        }
    }

    var speedMultiplierOnActivation: CGFloat {
        switch self {
        case .regular: return 1.0
        case .poke: return 0.90
        case .jStroke: return 0.95
        }
    }

    var steeringDelayRange: ClosedRange<CGFloat> {
        switch self {
        case .regular:
            return GameConstants.steeringResponseDelayMin...GameConstants.steeringResponseDelayMax
        case .poke:
            return 0.01...0.04
        case .jStroke:
            return 0.04...0.08
        }
    }

    func signedTorque(for side: CanoeSide) -> CGFloat {
        switch self {
        case .regular:
            return side == .left ? baseTorque : -baseTorque
        case .jStroke:
            return side == .left ? baseTorque : -baseTorque
        case .poke:
            return side == .left ? -baseTorque : baseTorque
        }
    }
}

struct StrokeInput {
    let type: StrokeType
    let side: CanoeSide
    let timestamp: TimeInterval
}
