import Foundation
import CoreGraphics

final class CanoePhysics {
    struct Environment {
        var current: CGVector = .zero
        var wind: CGVector = .zero
    }

    struct State {
        var position: CGPoint = .zero
        var heading: CGFloat = 0.0 // 0 = north/up
        var angularVelocity: CGFloat = 0.0
        var speed: CGFloat = 0.0
        var lateralDrift: CGFloat = 0.0
        var velocityDirection: CGFloat = 0.0
        var lastStroke: StrokeInput?
        var instability: CGFloat = 0.0
    }

    private struct PendingTorque {
        var torque: CGFloat
        var delayRemaining: CGFloat
    }

    private enum PushState {
        case inactive
        case boost(remaining: TimeInterval)
        case recovery(remaining: TimeInterval)
    }

    private(set) var state = State()
    private var torqueQueue: [PendingTorque] = []
    private var environment = Environment()
    private var pushState: PushState = .inactive

    init() {
        reset(position: .zero, heading: 0)
    }

    func reset(position: CGPoint, heading: CGFloat) {
        state = State(position: position, heading: heading, angularVelocity: 0, speed: GameConstants.comfortableCruiseSpeed, lateralDrift: 0, velocityDirection: heading, lastStroke: nil, instability: 0)
        torqueQueue.removeAll()
        pushState = .inactive
    }

    func setEnvironment(current: CGVector, wind: CGVector) {
        environment = Environment(current: current, wind: wind)
    }

    var effectiveSpeed: CGFloat {
        state.speed * currentSpeedMultiplier
    }

    func applyStroke(_ input: StrokeInput) {
        let thrust = input.type.forwardThrust
        state.speed = min(GameConstants.maximumSpeed, state.speed + thrust)
        state.speed *= input.type.speedMultiplierOnActivation

        let torque = adjustedTorque(for: input)
        torqueQueue.append(PendingTorque(
            torque: torque,
            delayRemaining: CGFloat.random(in: input.type.steeringDelayRange)
        ))

        state.lastStroke = input
    }

    func activatePush() {
        pushState = .boost(remaining: GameConstants.pushBoostDuration)
    }

    func applyEnvironmentalPush(_ push: CGVector, speedMultiplier: CGFloat, angularImpulse: CGFloat) {
        state.position.x += push.dx
        state.position.y += push.dy

        let lateral = CGPoint(x: cos(state.velocityDirection), y: -sin(state.velocityDirection))
        let lateralComponent = lateral.x * push.dx + lateral.y * push.dy
        state.lateralDrift += lateralComponent * 0.045
        state.angularVelocity += angularImpulse
        state.speed = max(0, min(GameConstants.maximumSpeed, state.speed * speedMultiplier))
    }

    func constrainHorizontalPosition(to limit: CGFloat) {
        let clampedX = min(max(state.position.x, -limit), limit)
        guard clampedX != state.position.x else { return }

        state.position.x = clampedX
        state.lateralDrift *= 0.25
        state.angularVelocity *= 0.85
    }

    func update(dt: CGFloat) {
        var appliedTorque: CGFloat = 0
        let bowAnchorBeforeTurn = bowAnchorPoint()
        let windCrossflow = windCrossflow()
        updatePushState(dt: TimeInterval(dt))
        let effectiveSpeed = self.effectiveSpeed

        for i in torqueQueue.indices.reversed() {
            torqueQueue[i].delayRemaining -= dt
            if torqueQueue[i].delayRemaining <= 0 {
                state.angularVelocity += torqueQueue[i].torque
                torqueQueue.remove(at: i)
            }
        }

        if state.speed > 0.2 {
            appliedTorque -= GameConstants.amaPassiveRightTorque
        }
        appliedTorque += windCrossflow * GameConstants.windTorqueFactor

        let baselineAcceleration = GameConstants.passiveForwardAcceleration * (GameConstants.comfortableCruiseSpeed - state.speed)
        let dragForce = -GameConstants.waterDragCoefficient * state.speed * abs(state.speed)
        let acceleration = baselineAcceleration + dragForce / GameConstants.canoeMass
        state.speed = max(0, min(GameConstants.maximumSpeed, state.speed + acceleration * dt))

        let rotationalDrag = -GameConstants.rotationalDragCoefficient * state.angularVelocity * abs(state.angularVelocity)
        let angularAcceleration = (appliedTorque + rotationalDrag) / GameConstants.canoeRotationalInertia
        state.angularVelocity += angularAcceleration * dt
        state.heading += state.angularVelocity * dt

        let headingDelta = shortestAngle(from: state.velocityDirection, to: state.heading)
        state.velocityDirection += headingDelta * min(1, GameConstants.crabCorrectionRate * dt)
        state.lateralDrift = headingDelta * effectiveSpeed * GameConstants.lateralSlipFactor
        state.lateralDrift += windCrossflow * GameConstants.windLateralInfluence

        let forward = CGPoint(x: sin(state.velocityDirection), y: cos(state.velocityDirection))
        let lateral = CGPoint(x: cos(state.velocityDirection), y: -sin(state.velocityDirection))
        let current = environment.current

        state.position.x += (forward.x * effectiveSpeed + lateral.x * state.lateralDrift + current.dx) * dt * 60
        state.position.y += (forward.y * effectiveSpeed + lateral.y * state.lateralDrift + current.dy) * dt * 60
        applyWindPivot(from: bowAnchorBeforeTurn, crossflow: windCrossflow, dt: dt)

        updateInstability(dt: dt, speed: effectiveSpeed)
    }

    private func adjustedTorque(for input: StrokeInput) -> CGFloat {
        var torque = input.type.signedTorque(for: input.side) * GameConstants.strokeTorqueScale
        let turningRight = torque > 0

        if turningRight {
            torque *= GameConstants.rightTurnResponsivenessMultiplier
        } else {
            torque *= GameConstants.leftTurnResistanceMultiplier
        }

        torque *= max(0.35, 1.0 - state.speed * GameConstants.speedTurnPenalty * 0.1)
        return torque
    }

    private var currentSpeedMultiplier: CGFloat {
        switch pushState {
        case .inactive:
            return 1.0
        case .boost:
            return GameConstants.pushBoostMultiplier
        case .recovery:
            return GameConstants.pushRecoveryMultiplier
        }
    }

    private func updatePushState(dt: TimeInterval) {
        switch pushState {
        case .inactive:
            break
        case .boost(let remaining):
            let updated = remaining - dt
            pushState = updated > 0 ? .boost(remaining: updated) : .recovery(remaining: GameConstants.pushRecoveryDuration)
        case .recovery(let remaining):
            let updated = remaining - dt
            pushState = updated > 0 ? .recovery(remaining: updated) : .inactive
        }
    }

    private func updateInstability(dt: CGFloat, speed: CGFloat) {
        let riskyRightTurn = max(0, state.angularVelocity) * max(0, speed - GameConstants.instabilityThreshold)
        let target = min(1, riskyRightTurn * 0.4)
        state.instability += (target - state.instability) * min(1, dt * 8)
    }

    private func windCrossflow() -> CGFloat {
        let lateral = CGPoint(x: cos(state.heading), y: -sin(state.heading))
        // Reverse the wind/canoe interaction so the shown wind direction
        // produces the opposite yaw/swing effect on the hull.
        return -(lateral.x * environment.wind.dx + lateral.y * environment.wind.dy)
    }

    private func bowAnchorPoint() -> CGPoint {
        let forward = CGPoint(x: sin(state.heading), y: cos(state.heading))
        return CGPoint(
            x: state.position.x + forward.x * GameConstants.windPivotOffset,
            y: state.position.y + forward.y * GameConstants.windPivotOffset
        )
    }

    private func applyWindPivot(from bowAnchor: CGPoint, crossflow: CGFloat, dt: CGFloat) {
        guard abs(crossflow) > 0.0001 else { return }

        let forward = CGPoint(x: sin(state.heading), y: cos(state.heading))
        let centeredOnBow = CGPoint(
            x: bowAnchor.x - forward.x * GameConstants.windPivotOffset,
            y: bowAnchor.y - forward.y * GameConstants.windPivotOffset
        )
        let blend = min(1, abs(crossflow) * GameConstants.windPivotBlendScale * dt * 60)
        state.position.x += (centeredOnBow.x - state.position.x) * blend
        state.position.y += (centeredOnBow.y - state.position.y) * blend
    }

    private func shortestAngle(from: CGFloat, to: CGFloat) -> CGFloat {
        var angle = to - from
        while angle > .pi { angle -= .pi * 2 }
        while angle < -.pi { angle += .pi * 2 }
        return angle
    }
}
