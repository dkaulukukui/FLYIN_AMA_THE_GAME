import Foundation
import CoreGraphics
import SpriteKit

struct GameConstants {
    static let fixedDeltaTime: CGFloat = 1.0 / 60.0

    static let canoeMass: CGFloat = 10.0
    static let canoeRotationalInertia: CGFloat = 8.0
    static let waterDragCoefficient: CGFloat = 0.30
    static let passiveForwardAcceleration: CGFloat = 0.28
    static let rotationalDragCoefficient: CGFloat = 2.0
    static let crabCorrectionRate: CGFloat = 2.0
    static let amaPassiveRightTorque: CGFloat = 0.0
    static let leftTurnResistanceMultiplier: CGFloat = 1.0
    static let rightTurnResponsivenessMultiplier: CGFloat = 1.0
    static let speedTurnPenalty: CGFloat = 0.12
    static let lateralSlipFactor: CGFloat = 0.18
    static let steeringResponseDelayMin: CGFloat = 0.05
    static let steeringResponseDelayMax: CGFloat = 0.12
    static let strokeTorqueScale: CGFloat = 0.80

    static let comfortableCruiseSpeed: CGFloat = 1.15
    static let maximumSpeed: CGFloat = 1.55
    static let instabilityThreshold: CGFloat = 1.55

    static let environmentUnitsPerKnot: CGFloat = 0.018
    static let environmentLevelStepKnots: CGFloat = 2.0
    static let environmentLevelVarianceKnots: CGFloat = 1.0
    static let windVariationFraction: CGFloat = 0.18
    static let windDirectionVariation: CGFloat = 0.22
    static let windOscillationRate: CGFloat = 0.55
    static let windTorqueFactor: CGFloat = 2.8
    static let windLateralInfluence: CGFloat = 0.22
    static let windPivotOffset: CGFloat = 20.0
    static let windPivotBlendScale: CGFloat = 0.14

    static let courseLengthOneWay: CGFloat = 3600.0
    static let laneWidth: CGFloat = 176.0
    static let laneWarningInset: CGFloat = 22.0
    static let buoyTurnZoneRadius: CGFloat = 64.0
    static let buoyTurnEntryPadding: CGFloat = 48.0
    static let buoyTurnClearanceDistance: CGFloat = 102.0
    static let buoyReturnHeadingThreshold: CGFloat = -0.18
    static let finishLineTolerance: CGFloat = 10.0
    static let lanePenaltySeconds: TimeInterval = 2.0
    static let buoyPenaltySeconds: TimeInterval = 3.0
    static let buoyPenaltyCooldown: TimeInterval = 0.9
    static let buoyCollisionRadius: CGFloat = 30.0
    static let buoyPushbackStrength: CGFloat = 1.15
    static let buoyImpactSpeedMultiplier: CGFloat = 0.93
    static let buoyAngularKick: CGFloat = 0.012
    static let buoyReturnStrength: CGFloat = 0.06
    static let buoyReturnDamping: CGFloat = 0.17
    static let buoyMaxOffset: CGFloat = 20.0

    static let pushCooldown: TimeInterval = 30.0
    static let pushBoostDuration: TimeInterval = 10.0
    static let pushRecoveryDuration: TimeInterval = 7.0
    static let pushBoostMultiplier: CGFloat = 1.25
    static let pushRecoveryMultiplier: CGFloat = 0.75

    static let staminaPassiveFloor: CGFloat = 0.60
    static let staminaPassiveDrainDuration: TimeInterval = 120.0
    static let staminaPushCost: CGFloat = 0.10
    static let staminaPushTemporaryDip: CGFloat = 0.20
    static let staminaPokeCostPerSecond: CGFloat = 0.01
    static let staminaJStrokeCost: CGFloat = 0.002
    static let minimumCruiseFactorAtZeroStamina: CGFloat = 0.55
    static let minimumRecoveryFactorAtZeroStamina: CGFloat = 0.20

    static let pokeComboWindow: TimeInterval = 0.42
    static let pokeComboMaxCount: Int = 5
    static let pokeInitialTorqueFactor: CGFloat = 0.55
    static let pokeMaxTorqueFactor: CGFloat = 1.10
    static let pokeInitialSpeedMultiplier: CGFloat = 0.97
    static let pokeMinimumSpeedMultiplier: CGFloat = 0.88

    static let threeStarTime: TimeInterval = 115.0
    static let twoStarTime: TimeInterval = 145.0
}

enum GamePalette {
    static let deepOcean = SKColor(red: 0.02, green: 0.16, blue: 0.45, alpha: 1)
    static let oceanA = SKColor(red: 0.00, green: 0.48, blue: 0.82, alpha: 1)
    static let oceanB = SKColor(red: 0.13, green: 0.81, blue: 0.92, alpha: 1)
    static let foam = SKColor(red: 0.96, green: 0.99, blue: 1.00, alpha: 1)
    static let canoeWood = SKColor(red: 0.86, green: 0.53, blue: 0.23, alpha: 1)
    static let ama = SKColor(red: 1.00, green: 0.90, blue: 0.38, alpha: 1)
    static let buoy = SKColor(red: 1.00, green: 0.26, blue: 0.53, alpha: 1)
    static let uiDark = SKColor(red: 0.08, green: 0.12, blue: 0.28, alpha: 1)
    static let uiLight = SKColor(red: 1.00, green: 0.96, blue: 0.76, alpha: 1)
    static let warning = SKColor(red: 1.00, green: 0.85, blue: 0.18, alpha: 1)
    static let danger = SKColor(red: 0.92, green: 0.22, blue: 0.30, alpha: 1)
    static let success = SKColor(red: 0.22, green: 0.90, blue: 0.53, alpha: 1)
    static let surfPink = SKColor(red: 1.00, green: 0.42, blue: 0.68, alpha: 1)
    static let surfPurple = SKColor(red: 0.42, green: 0.34, blue: 0.76, alpha: 1)
    static let sunOrange = SKColor(red: 1.00, green: 0.58, blue: 0.12, alpha: 1)
    static let sand = SKColor(red: 0.95, green: 0.84, blue: 0.50, alpha: 1)
    static let panelFill = SKColor(red: 0.98, green: 0.92, blue: 0.60, alpha: 0.94)
    static let panelShadow = SKColor(red: 0.05, green: 0.08, blue: 0.18, alpha: 0.40)
}
