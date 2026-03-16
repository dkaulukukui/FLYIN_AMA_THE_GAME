import CoreGraphics

final class CanoePhysics {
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

    private(set) var state = State()
    private var torqueQueue: [PendingTorque] = []

    init() {
        reset(position: .zero, heading: 0)
    }

    func reset(position: CGPoint, heading: CGFloat) {
        state = State(position: position, heading: heading, angularVelocity: 0, speed: GameConstants.comfortableCruiseSpeed, lateralDrift: 0, velocityDirection: heading, lastStroke: nil, instability: 0)
        torqueQueue.removeAll()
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
        state.lateralDrift = headingDelta * state.speed * GameConstants.lateralSlipFactor

        let forward = CGPoint(x: sin(state.velocityDirection), y: cos(state.velocityDirection))
        let lateral = CGPoint(x: cos(state.velocityDirection), y: -sin(state.velocityDirection))

        state.position.x += (forward.x * state.speed + lateral.x * state.lateralDrift) * dt * 60
        state.position.y += (forward.y * state.speed + lateral.y * state.lateralDrift) * dt * 60

        updateInstability(dt: dt)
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

    private func updateInstability(dt: CGFloat) {
        let riskyRightTurn = max(0, state.angularVelocity) * max(0, state.speed - GameConstants.instabilityThreshold)
        let target = min(1, riskyRightTurn * 0.4)
        state.instability += (target - state.instability) * min(1, dt * 8)
    }

    private func shortestAngle(from: CGFloat, to: CGFloat) -> CGFloat {
        var angle = to - from
        while angle > .pi { angle -= .pi * 2 }
        while angle < -.pi { angle += .pi * 2 }
        return angle
    }
}
