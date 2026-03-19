import Foundation
import CoreGraphics

enum LevelCatalog {
    static let totalLevels = 12
    static let allLevels: [LevelData] = (1...totalLevels).map(makeLevel)

    static var firstLevel: LevelData { allLevels[0] }

    static func nextLevel(after level: LevelData) -> LevelData? {
        guard level.number < totalLevels else { return nil }
        return allLevels[level.number]
    }

    private static func makeLevel(number: Int) -> LevelData {
        let currentAngle = pseudoAngle(seed: number * 37 + 11)
        let windAngle = pseudoAngle(seed: number * 59 + 17)
        let windPhase = pseudoUnit(seed: number * 73 + 5) * .pi * 2
        let currentKnots = targetKnots(for: number, seed: number * 101 + 7)
        let windKnots = targetKnots(for: number, seed: number * 131 + 13)

        return LevelData(
            number: number,
            name: "Regatta Level \(number)",
            scoreKey: number == 1 ? "the_buoy_turn" : "regatta_level_\(number)",
            startPosition: CGPoint(x: 0, y: -140),
            startLineY: 0,
            startHeading: 0,
            turnBuoyPosition: CGPoint(x: 0, y: GameConstants.courseLengthOneWay),
            laneWidth: GameConstants.laneWidth,
            waterCurrent: vector(angle: currentAngle, magnitude: environmentUnits(fromKnots: currentKnots)),
            baseWind: vector(angle: windAngle, magnitude: environmentUnits(fromKnots: windKnots)),
            windVariationFraction: GameConstants.windVariationFraction,
            windDirectionVariation: GameConstants.windDirectionVariation,
            windOscillationRate: GameConstants.windOscillationRate,
            windPhase: windPhase
        )
    }

    private static func vector(angle: CGFloat, magnitude: CGFloat) -> CGVector {
        CGVector(dx: cos(angle) * magnitude, dy: sin(angle) * magnitude)
    }

    private static func targetKnots(for levelNumber: Int, seed: Int) -> CGFloat {
        guard levelNumber > 1 else { return 0 }
        let baseKnots = CGFloat(levelNumber - 1) * GameConstants.environmentLevelStepKnots
        let variance = pseudoSignedUnit(seed: seed) * GameConstants.environmentLevelVarianceKnots
        return max(0, baseKnots + variance)
    }

    private static func environmentUnits(fromKnots knots: CGFloat) -> CGFloat {
        knots * GameConstants.environmentUnitsPerKnot
    }

    private static func pseudoAngle(seed: Int) -> CGFloat {
        pseudoUnit(seed: seed) * .pi * 2
    }

    private static func pseudoSignedUnit(seed: Int) -> CGFloat {
        pseudoUnit(seed: seed) * 2 - 1
    }

    private static func pseudoUnit(seed: Int) -> CGFloat {
        let value = sin(CGFloat(seed) * 12.9898 + 78.233) * 43758.5453
        return value - floor(value)
    }
}
