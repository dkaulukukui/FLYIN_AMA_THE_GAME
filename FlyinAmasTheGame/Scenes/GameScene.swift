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
    private let pauseOverlay = SKNode()
    private let overlayDimmer = SKSpriteNode(color: .black, size: .zero)
    private let pausePanel = SKShapeNode(rectOf: CGSize(width: 220, height: 276), cornerRadius: 14)
    private let resumeButton = SKShapeNode(rectOf: CGSize(width: 150, height: 40), cornerRadius: 10)
    private let resumeLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let restartButton = SKShapeNode(rectOf: CGSize(width: 150, height: 40), cornerRadius: 10)
    private let restartLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let skipButton = SKShapeNode(rectOf: CGSize(width: 150, height: 40), cornerRadius: 10)
    private let skipLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let quitButton = SKShapeNode(rectOf: CGSize(width: 150, height: 40), cornerRadius: 10)
    private let quitLabel = SKLabelNode(fontNamed: "Menlo-Bold")

    private var lastUpdateTime: TimeInterval = 0
    private var accumulator: CGFloat = 0
    private var raceStarted = false
    private var raceFinished = false
    private var gameplayPaused = false
    private var raceTime: TimeInterval = 0
    private var countdown: Int = 3
    private var countdownElapsed: TimeInterval = 0
    private var furthestCourseY: CGFloat = 0
    private var enteredTurnZone = false
    private var reachedBuoyGate = false
    private var warningStatus: String?
    private var penaltyTime: TimeInterval = 0
    private var penaltyStatus: String?
    private var penaltyStatusRemaining: TimeInterval = 0
    private var isOutsideLane = false
    private var lastBuoyPenaltyTime: TimeInterval = -.greatestFiniteMagnitude
    private var finishSummary: String?
    private var pendingResultsPresentation = false
    private var environmentTime: TimeInterval = 0
    private var currentWind: CGVector = .zero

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
        cameraNode.addChild(pauseOverlay)

        hud.layout(in: size)
        input.layout(in: size)
        input.setControlsFlipped(false)
        setupPauseUI()
        input.setEnabled(false)
        input.onStroke = { [weak self] stroke in
            guard let self else { return }
            guard self.raceStarted, !self.raceFinished, !self.gameplayPaused else { return }
            self.physicsModel.applyStroke(stroke)
            self.canoe.pulseStroke(side: stroke.side)
            AudioManager.shared.playStroke(stroke.type)
        }
        input.onPush = { [weak self] in
            guard let self else { return }
            guard self.raceStarted, !self.raceFinished, !self.gameplayPaused else { return }
            self.physicsModel.activatePush()
            self.warningStatus = "PUSH BOOST"
        }

        physicsModel.reset(position: level.startPosition, heading: level.startHeading)
        currentWind = level.windVector(at: environmentTime)
        physicsModel.setEnvironment(current: level.waterCurrent, wind: currentWind)
        furthestCourseY = level.startPosition.y
        enteredTurnZone = false
        reachedBuoyGate = false
        canoe.sync(with: physicsModel.state)
        updateHUD()
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = lastUpdateTime == 0 ? 1.0 / 60.0 : min(1.0 / 30.0, currentTime - lastUpdateTime)
        lastUpdateTime = currentTime
        accumulator += dt

        if !gameplayPaused {
            environmentTime += dt
            currentWind = level.windVector(at: environmentTime)
            handleCountdown(dt: dt)
            input.update(currentTime: currentTime)
        }

        while accumulator >= GameConstants.fixedDeltaTime {
            if gameplayPaused {
                accumulator -= GameConstants.fixedDeltaTime
                continue
            }

            if raceStarted && !raceFinished {
                let previousPosition = physicsModel.state.position
                raceTime += TimeInterval(GameConstants.fixedDeltaTime)
                physicsModel.setEnvironment(current: level.waterCurrent, wind: currentWind)
                physicsModel.update(dt: GameConstants.fixedDeltaTime)
                physicsModel.constrainHorizontalPosition(to: horizontalPlayLimit)
                furthestCourseY = max(furthestCourseY, physicsModel.state.position.y)
                evaluateCourse(previousPosition: previousPosition)
            }
            updatePenaltyStatus(dt: TimeInterval(GameConstants.fixedDeltaTime))
            accumulator -= GameConstants.fixedDeltaTime
        }

        if pendingResultsPresentation {
            presentResultsScene()
            return
        }

        syncScene(currentTime: currentTime)
    }

    private func handleCountdown(dt: TimeInterval) {
        guard !raceStarted else { return }
        countdownElapsed += dt
        warningStatus = nil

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

    private func evaluateCourse(previousPosition: CGPoint) {
        let state = physicsModel.state
        let laneOffset = abs(state.position.x)
        let laneHalfWidth = level.laneWidth * 0.5
        let warningThreshold = max(0, laneHalfWidth - GameConstants.laneWarningInset)
        let startLineY = level.startLineY
        let buoyApproachY = level.turnBuoyPosition.y - GameConstants.buoyTurnZoneRadius * 4
        warningStatus = nil

        if laneOffset > laneHalfWidth {
            if !isOutsideLane {
                applyPenalty(GameConstants.lanePenaltySeconds, status: "LANE +2.0S")
            }
            isOutsideLane = true
            warningStatus = "OUTSIDE LANE"
        } else {
            isOutsideLane = false
            if laneOffset > warningThreshold {
                warningStatus = "LANE WARNING"
            }
        }

        let buoyPosition = course.currentTurnBuoyPosition
        let toCanoe = CGVector(
            dx: state.position.x - buoyPosition.x,
            dy: state.position.y - buoyPosition.y
        )
        let distanceToBuoy = hypot(toCanoe.dx, toCanoe.dy)
        handleBuoyContact(distanceToBuoy: distanceToBuoy, toCanoe: toCanoe)

        if !reachedBuoyGate && !enteredTurnZone && warningStatus == nil && furthestCourseY >= buoyApproachY {
            warningStatus = "TURN APPROACHING"
        }

        if !enteredTurnZone && distanceToBuoy <= GameConstants.buoyTurnZoneRadius + GameConstants.buoyTurnEntryPadding {
            enteredTurnZone = true
        }

        let fullyPastBuoy = state.position.y <= buoyPosition.y - GameConstants.buoyTurnClearanceDistance
        let movingTowardStart = state.position.y < previousPosition.y
        let facingTowardStart = cos(state.heading) <= GameConstants.buoyReturnHeadingThreshold

        if !reachedBuoyGate && enteredTurnZone && fullyPastBuoy && movingTowardStart && facingTowardStart {
            reachedBuoyGate = true
            input.setControlsFlipped(true)
            setPenaltyStatus("TURN COMPLETE")
        }

        let crossedFinishLine = previousPosition.y > startLineY &&
            state.position.y <= startLineY &&
            state.position.y < previousPosition.y

        if reachedBuoyGate && crossedFinishLine {
            finishRace()
        }
    }

    private func syncScene(currentTime: TimeInterval) {
        let state = physicsModel.state
        canoe.sync(with: state)
        cameraNode.position = CGPoint(x: 0, y: state.position.y + size.height / 6.0)
        ocean.update(cameraPosition: cameraNode.position, dt: GameConstants.fixedDeltaTime)
        course.update(cameraPosition: cameraNode.position, dt: GameConstants.fixedDeltaTime, time: currentTime)
        updateHUD()
    }

    private func updateHUD() {
        let status = gameplayPaused ? "PAUSED" : (countdownStatus ?? finishSummary ?? penaltyStatus ?? warningStatus)
        hud.update(
            speed: physicsModel.effectiveSpeed,
            heading: physicsModel.state.heading,
            elapsed: raceTime,
            penalties: penaltyTime,
            lastStroke: physicsModel.state.lastStroke,
            crewStamina: physicsModel.state.crewStamina,
            levelNumber: level.number,
            current: level.waterCurrent,
            wind: currentWind,
            status: status
        )
    }

    private func finishRace() {
        guard !raceFinished else { return }
        raceFinished = true
        gameplayPaused = false
        pauseOverlay.isHidden = true
        input.setEnabled(false)
        let finalTime = raceTime + penaltyTime
        let rank = HighScoreStore.record(time: finalTime, for: level)
        finishSummary = "FINISH \(HighScoreStore.formattedTime(finalTime))  #\(rank + 1)"
        pendingResultsPresentation = true
    }

    private func presentResultsScene() {
        guard pendingResultsPresentation else { return }
        pendingResultsPresentation = false
        let scene = ResultsScene(
            size: size,
            level: level,
            nextLevel: LevelCatalog.nextLevel(after: level),
            rawTime: raceTime,
            penaltyTime: penaltyTime
        )
        scene.scaleMode = .aspectFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }

    private func resetRace() {
        let scene = GameScene(size: size, level: level)
        scene.scaleMode = .aspectFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }

    private var countdownStatus: String? {
        guard !raceStarted else { return nil }
        return countdown > 0 ? "\(countdown)" : "GO"
    }

    private func applyPenalty(_ seconds: TimeInterval, status: String) {
        penaltyTime += seconds
        setPenaltyStatus(status)
    }

    private func setPenaltyStatus(_ status: String) {
        penaltyStatus = status
        penaltyStatusRemaining = 1.2
    }

    private func updatePenaltyStatus(dt: TimeInterval) {
        guard penaltyStatusRemaining > 0 else {
            penaltyStatus = nil
            return
        }

        penaltyStatusRemaining -= dt
        if penaltyStatusRemaining <= 0 {
            penaltyStatus = nil
        }
    }

    private func handleBuoyContact(distanceToBuoy: CGFloat, toCanoe: CGVector) {
        guard distanceToBuoy < GameConstants.buoyCollisionRadius else { return }

        let safeDistance = max(distanceToBuoy, 0.001)
        let normal = CGVector(dx: toCanoe.dx / safeDistance, dy: toCanoe.dy / safeDistance)
        let overlap = GameConstants.buoyCollisionRadius - safeDistance
        let pushScale = overlap * 0.7 + physicsModel.state.speed * GameConstants.buoyPushbackStrength
        let canoePush = CGVector(dx: normal.dx * pushScale, dy: normal.dy * pushScale)
        let angularImpulse = normal.dx * GameConstants.buoyAngularKick

        physicsModel.applyEnvironmentalPush(
            canoePush,
            speedMultiplier: GameConstants.buoyImpactSpeedMultiplier,
            angularImpulse: angularImpulse
        )
        course.applyTurnBuoyImpulse(
            CGVector(dx: -normal.dx * (0.55 + overlap * 0.08), dy: -normal.dy * (0.55 + overlap * 0.08))
        )

        guard raceTime - lastBuoyPenaltyTime >= GameConstants.buoyPenaltyCooldown else { return }
        lastBuoyPenaltyTime = raceTime
        applyPenalty(GameConstants.buoyPenaltySeconds, status: "BUOY +3.0S")
        AudioManager.shared.playBonk()
    }

    private var horizontalPlayLimit: CGFloat {
        min(level.laneWidth * 0.5 + 24, size.width * 0.5 - 54)
    }

    private func setupPauseUI() {
        overlayDimmer.size = CGSize(width: size.width, height: size.height)
        overlayDimmer.alpha = 0.45
        overlayDimmer.zPosition = 0

        pausePanel.fillColor = GamePalette.uiDark.withAlphaComponent(0.92)
        pausePanel.strokeColor = GamePalette.uiLight
        pausePanel.lineWidth = 4
        pausePanel.zPosition = 1

        let pauseTitle = SKLabelNode(fontNamed: "Menlo-Bold")
        pauseTitle.text = "PAUSED"
        pauseTitle.fontSize = 24
        pauseTitle.fontColor = GamePalette.warning
        pauseTitle.position = CGPoint(x: 0, y: 76)
        pauseTitle.zPosition = 2
        pausePanel.addChild(pauseTitle)

        resumeButton.fillColor = GamePalette.success.withAlphaComponent(0.92)
        resumeButton.strokeColor = GamePalette.uiLight
        resumeButton.lineWidth = 3
        resumeButton.position = CGPoint(x: 0, y: 44)
        resumeButton.name = "resume_button"
        resumeButton.zPosition = 2

        resumeLabel.text = "RESUME"
        resumeLabel.fontSize = 17
        resumeLabel.fontColor = GamePalette.uiDark
        resumeLabel.verticalAlignmentMode = .center
        resumeLabel.position = CGPoint(x: 0, y: -5)
        resumeLabel.zPosition = 3
        resumeButton.addChild(resumeLabel)

        restartButton.fillColor = GamePalette.surfPink.withAlphaComponent(0.92)
        restartButton.strokeColor = GamePalette.uiLight
        restartButton.lineWidth = 3
        restartButton.position = CGPoint(x: 0, y: -4)
        restartButton.name = "restart_button"
        restartButton.zPosition = 2

        restartLabel.text = "RESTART"
        restartLabel.fontSize = 17
        restartLabel.fontColor = GamePalette.uiLight
        restartLabel.verticalAlignmentMode = .center
        restartLabel.position = CGPoint(x: 0, y: -5)
        restartLabel.zPosition = 3
        restartButton.addChild(restartLabel)

        skipButton.fillColor = GamePalette.warning.withAlphaComponent(0.92)
        skipButton.strokeColor = GamePalette.uiLight
        skipButton.lineWidth = 3
        skipButton.position = CGPoint(x: 0, y: -52)
        skipButton.name = "skip_button"
        skipButton.zPosition = 2

        skipLabel.text = "SKIP LEVEL"
        skipLabel.fontSize = 17
        skipLabel.fontColor = GamePalette.uiDark
        skipLabel.verticalAlignmentMode = .center
        skipLabel.position = CGPoint(x: 0, y: -5)
        skipLabel.zPosition = 3
        skipButton.addChild(skipLabel)

        quitButton.fillColor = GamePalette.uiDark.withAlphaComponent(0.95)
        quitButton.strokeColor = GamePalette.uiLight
        quitButton.lineWidth = 3
        quitButton.position = CGPoint(x: 0, y: -100)
        quitButton.name = "quit_button"
        quitButton.zPosition = 2

        quitLabel.text = "QUIT"
        quitLabel.fontSize = 17
        quitLabel.fontColor = GamePalette.uiLight
        quitLabel.verticalAlignmentMode = .center
        quitLabel.position = CGPoint(x: 0, y: -5)
        quitLabel.zPosition = 3
        quitButton.addChild(quitLabel)

        pauseOverlay.zPosition = 500
        pauseOverlay.isHidden = true
        pauseOverlay.addChild(overlayDimmer)
        pauseOverlay.addChild(pausePanel)
        pauseOverlay.addChild(resumeButton)
        pauseOverlay.addChild(restartButton)
        pauseOverlay.addChild(skipButton)
        pauseOverlay.addChild(quitButton)
    }

    private func togglePause() {
        guard !raceFinished else { return }

        gameplayPaused.toggle()
        pauseOverlay.isHidden = !gameplayPaused
        input.setEnabled(raceStarted && !gameplayPaused)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !gameplayPaused else { return }
        input.handleTouchesBegan(touches, in: cameraNode)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !gameplayPaused else { return }
        input.handleTouchesMoved(touches, in: cameraNode)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        input.handleTouchesCancelled(touches)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: cameraNode)
        let tappedNodes = cameraNode.nodes(at: location)

        if gameplayPaused && tappedNodes.contains(where: { $0.name == "resume_button" || $0.parent?.name == "resume_button" }) {
            togglePause()
            return
        }

        if gameplayPaused && tappedNodes.contains(where: { $0.name == "restart_button" || $0.parent?.name == "restart_button" }) {
            resetRace()
            return
        }

        if gameplayPaused && tappedNodes.contains(where: { $0.name == "skip_button" || $0.parent?.name == "skip_button" }) {
            skipLevelForTesting()
            return
        }

        if gameplayPaused && tappedNodes.contains(where: { $0.name == "quit_button" || $0.parent?.name == "quit_button" }) {
            let scene = MenuScene(size: size)
            scene.scaleMode = .aspectFill
            view?.presentScene(scene, transition: .fade(withDuration: 0.35))
            return
        }

        if !gameplayPaused && input.handleTouchesEnded(touches, in: cameraNode) {
            return
        }

        if isPauseTap(location) {
            togglePause()
        }
    }

    private func isPauseTap(_ location: CGPoint) -> Bool {
        guard !raceFinished else { return false }
        let pauseRect = CGRect(
            x: -92,
            y: size.height / 6.0,
            width: 184,
            height: size.height / 3.0
        )
        return pauseRect.contains(location)
    }

    private func skipLevelForTesting() {
        let scene: SKScene
        if let nextLevel = LevelCatalog.nextLevel(after: level) {
            scene = GameScene(size: size, level: nextLevel)
        } else {
            scene = MenuScene(size: size)
        }
        scene.scaleMode = .aspectFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }
}
