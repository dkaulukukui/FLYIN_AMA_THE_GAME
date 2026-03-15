import SpriteKit

final class GameScene: SKScene {
    private let level: LevelData
    private let physicsModel = CanoePhysics()
    private let canoe = CanoeSprite()
    private let hud = HUD()
    private let input = ButtonInputProvider()
    private var ocean: OceanBackground!
    private var course: CourseMarkers!
    private let world = SKNode()
    private let cameraNode = SKCameraNode()

    private var lastUpdateTime: TimeInterval = 0
    private var accumulator: CGFloat = 0
    private var raceStarted = false
    private var raceFinished = false
    private var raceTime: TimeInterval = 0
    private var countdown: Int = 3
    private var countdownElapsed: TimeInterval = 0
    private var roundedBuoy = false
    private var warningStatus: String?
    private var offCourseTime: TimeInterval = 0

    init(size: CGSize, level: LevelData) {
        self.level = level
        super.init(size: size)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMove(to view: SKView) {
        backgroundColor = GamePalette.deepOcean
        removeAllChildren()

        addChild(world)
        ocean = OceanBackground(sceneSize: size)
        world.addChild(ocean)
        course = CourseMarkers(level: level)
        world.addChild(course)
        world.addChild(canoe)

        camera = cameraNode
        addChild(cameraNode)
        cameraNode.addChild(hud)
        cameraNode.addChild(input)

        hud.layout(in: size)
        input.layout(in: size)
        input.setEnabled(false)
        input.onStroke = { [weak self] stroke in
            guard let self else { return }
            guard self.raceStarted, !self.raceFinished else { return }
            self.physicsModel.applyStroke(stroke)
            self.canoe.pulseStroke(side: stroke.side)
            AudioManager.shared.playStroke(stroke.type)
        }

        physicsModel.reset(position: level.startPosition, heading: level.startHeading)
        canoe.sync(with: physicsModel.state)
        updateHUD()
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = lastUpdateTime == 0 ? 1.0 / 60.0 : min(1.0 / 30.0, currentTime - lastUpdateTime)
        lastUpdateTime = currentTime
        accumulator += dt

        handleCountdown(dt: dt)
        input.update(currentTime: currentTime)

        while accumulator >= GameConstants.fixedDeltaTime {
            if raceStarted && !raceFinished {
                raceTime += TimeInterval(GameConstants.fixedDeltaTime)
                physicsModel.update(dt: GameConstants.fixedDeltaTime)
                evaluateCourse()
            }
            accumulator -= GameConstants.fixedDeltaTime
        }

        syncScene(currentTime: currentTime)
    }

    private func handleCountdown(dt: TimeInterval) {
        guard !raceStarted else { return }
        countdownElapsed += dt
        warningStatus = countdown > 0 ? "\(countdown)" : "GO"

        if countdownElapsed >= 1.0 {
            AudioManager.shared.playStartBeep()
            countdownElapsed = 0
            countdown -= 1
            if countdown < 0 {
                raceStarted = true
                input.setEnabled(true)
                warningStatus = nil
            }
        }
    }

    private func evaluateCourse() {
        let state = physicsModel.state
        let laneOffset = abs(state.position.x)

        if laneOffset > GameConstants.offCourseDisqualifyDistance {
            offCourseTime += TimeInterval(GameConstants.fixedDeltaTime)
            warningStatus = "OFF COURSE"
            if offCourseTime > 5 {
                resetRace()
            }
        } else {
            offCourseTime = 0
            if laneOffset > GameConstants.offCourseWarningDistance {
                warningStatus = "LANE WARNING"
            } else {
                warningStatus = nil
            }
        }

        let distanceToBuoy = hypot(state.position.x - level.turnBuoyPosition.x, state.position.y - level.turnBuoyPosition.y)
        if distanceToBuoy < 16 {
            physicsModel.applyStroke(StrokeInput(type: .poke, side: .left, timestamp: raceTime))
            AudioManager.shared.playBonk()
        }

        if !roundedBuoy, distanceToBuoy < GameConstants.buoyTurnZoneRadius {
            let headingDegrees = normalizedDegrees(from: state.heading)
            if state.position.y >= level.turnBuoyPosition.y - 8 && headingDegrees > 150 && headingDegrees < 210 {
                roundedBuoy = true
            }
        }

        if roundedBuoy, state.position.y < 8 {
            let headingDegrees = normalizedDegrees(from: state.heading)
            if headingDegrees > 150 && headingDegrees < 210 {
                finishRace()
            }
        }
    }

    private func syncScene(currentTime: TimeInterval) {
        let state = physicsModel.state
        canoe.sync(with: state)
        cameraNode.position = CGPoint(x: 0, y: state.position.y + size.height / 6.0)
        ocean.update(cameraPosition: cameraNode.position, dt: GameConstants.fixedDeltaTime)
        course.update(cameraPosition: cameraNode.position, time: currentTime)
        updateHUD()
    }

    private func updateHUD() {
        hud.update(speed: physicsModel.state.speed, heading: physicsModel.state.heading, elapsed: raceTime, lastStroke: physicsModel.state.lastStroke, status: warningStatus)
    }

    private func finishRace() {
        guard !raceFinished else { return }
        raceFinished = true
        input.setEnabled(false)
        let scene = ResultsScene(size: size, finishTime: raceTime)
        scene.scaleMode = .aspectFill
        view?.presentScene(scene, transition: .crossFade(withDuration: 0.5))
    }

    private func resetRace() {
        let scene = GameScene(size: size, level: level)
        scene.scaleMode = .aspectFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }

    private func normalizedDegrees(from heading: CGFloat) -> CGFloat {
        var degrees = heading * 180 / .pi
        while degrees < 0 { degrees += 360 }
        while degrees >= 360 { degrees -= 360 }
        return degrees
    }
}
