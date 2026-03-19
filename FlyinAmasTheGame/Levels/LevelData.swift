import Foundation
import CoreGraphics

struct LevelData {
    let number: Int
    let name: String
    let scoreKey: String
    let startPosition: CGPoint
    let startLineY: CGFloat
    let startHeading: CGFloat
    let turnBuoyPosition: CGPoint
    let laneWidth: CGFloat
    let waterCurrent: CGVector
    let baseWind: CGVector
    let windVariationFraction: CGFloat
    let windDirectionVariation: CGFloat
    let windOscillationRate: CGFloat
    let windPhase: CGFloat

    func windVector(at time: TimeInterval) -> CGVector {
        let baseMagnitude = hypot(baseWind.dx, baseWind.dy)
        guard baseMagnitude > 0.0001 else { return .zero }

        let phaseTime = CGFloat(time)
        let baseAngle = atan2(baseWind.dy, baseWind.dx)
        let magnitude = max(
            0,
            baseMagnitude * (1 + sin(phaseTime * windOscillationRate + windPhase) * windVariationFraction)
        )
        let directionOffset = cos(phaseTime * (windOscillationRate * 0.63) + windPhase * 1.37) * windDirectionVariation
        let angle = baseAngle + directionOffset

        return CGVector(dx: cos(angle) * magnitude, dy: sin(angle) * magnitude)
    }
}
