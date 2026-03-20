import GameplayKit
import SpriteKit

final class GameScene: SKScene {
    private let level: LevelData
    private var settings: GameSettings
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
    private let pausePanel = SKShapeNode(rectOf: CGSize(width: 220, height: 332), cornerRadius: 14)
    private let resumeButton = SKShapeNode(rectOf: CGSize(width: 150, height: 40), cornerRadius: 10)
    private let resumeLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let restartButton = SKShapeNode(rectOf: CGSize(width: 150, height: 40), cornerRadius: 10)
    private let restartLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let skipButton = SKShapeNode(rectOf: CGSize(width: 150, height: 40), cornerRadius: 10)
    private let skipLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let settingsButton = SKShapeNode(rectOf: CGSize(width: 150, height: 40), cornerRadius: 10)
    private let settingsLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let quitButton = SKShapeNode(rectOf: CGSize(width: 150, height: 40), cornerRadius: 10)
    private let quitLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let pauseSettingsPanel = SKShapeNode(rectOf: CGSize(width: 268, height: 330), cornerRadius: 14)
    private let pauseSettingsDoneButton = SKShapeNode(rectOf: CGSize(width: 126, height: 36), cornerRadius: 10)
    private let pauseSettingsDoneLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let orientationFixedButton = SKShapeNode(rectOf: CGSize(width: 74, height: 34), cornerRadius: 10)
    private let orientationFixedLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let orientationAutoButton = SKShapeNode(rectOf: CGSize(width: 74, height: 34), cornerRadius: 10)
    private let orientationAutoLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let orientationAdjustableButton = SKShapeNode(rectOf: CGSize(width: 110, height: 34), cornerRadius: 10)
    private let orientationAdjustableLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let inputGestureButton = SKShapeNode(rectOf: CGSize(width: 96, height: 34), cornerRadius: 10)
    private let inputGestureLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let inputButtonsButton = SKShapeNode(rectOf: CGSize(width: 96, height: 34), cornerRadius: 10)
    private let inputButtonsLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let flipControlsButton = SKShapeNode(rectOf: CGSize(width: 168, height: 36), cornerRadius: 10)
    private let flipControlsLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private var raceStateMachine: GKStateMachine!

    private var lastUpdateTime: TimeInterval = 0
    private var currentFrameTime: TimeInterval = 0
    private var accumulator: CGFloat = 0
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
    private var resultsPresentationQueued = false
    private var environmentTime: TimeInterval = 0
    private var currentWind: CGVector = .zero
    private var manualFlipAvailable = false
    private var pauseSettingsVisible = false
    private var pausedStateResumeType: AnyClass = CountdownState.self

    private var raceStarted: Bool {
        guard raceStateMachine != nil else { return false }
        return !(raceStateMachine.currentState is CountdownState)
    }

    private var raceFinished: Bool {
        raceStateMachine?.currentState is FinishedState
    }

    private var gameplayPaused: Bool {
        raceStateMachine?.currentState is PausedState
    }

    init(size: CGSize, level: LevelData) {
        self.level = level
        self.settings = GameSettingsStore.load()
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
        cameraNode.addChild(flipControlsButton)
        cameraNode.addChild(pauseOverlay)

        configureRaceStateMachine()
        hud.layout(in: size)
        input.layout(in: size)
        setupManualFlipButton()
        setupPauseUI()
        applySettingsToCurrentRace(resetManualFlip: true)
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
        raceStateMachine.enter(CountdownState.self)
        updateHUD()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard oldSize != size, ocean != nil else { return }
        overlayDimmer.size = CGSize(width: size.width, height: size.height)
        hud.layout(in: size)
        input.layout(in: size)
        ocean.resize(to: size)
        setupManualFlipButton()
        syncScene(currentTime: lastUpdateTime)
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = lastUpdateTime == 0 ? 1.0 / 60.0 : min(1.0 / 30.0, currentTime - lastUpdateTime)
        lastUpdateTime = currentTime
        currentFrameTime = currentTime
        raceStateMachine.update(deltaTime: dt)

        if resultsPresentationQueued {
            presentResultsScene()
            return
        }

        syncScene(currentTime: currentTime)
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
            applySettingsToCurrentRace(resetManualFlip: false)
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
        raceStateMachine.enter(FinishedState.self)
    }

    private func presentResultsScene() {
        guard resultsPresentationQueued else { return }
        resultsPresentationQueued = false
        let scene = ResultsScene(
            size: size,
            level: level,
            nextLevel: LevelCatalog.nextLevel(after: level),
            rawTime: raceTime,
            penaltyTime: penaltyTime
        )
        scene.scaleMode = .resizeFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }

    private func resetRace() {
        let scene = GameScene(size: size, level: level)
        scene.scaleMode = .resizeFill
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
        pausePanel.position = CGPoint(x: 0, y: -10)
        pausePanel.zPosition = 1

        let pauseTitle = SKLabelNode(fontNamed: "Menlo-Bold")
        pauseTitle.text = "PAUSED"
        pauseTitle.fontSize = 24
        pauseTitle.fontColor = GamePalette.warning
        pauseTitle.position = CGPoint(x: 0, y: 106)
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

        settingsButton.fillColor = GamePalette.surfPurple.withAlphaComponent(0.92)
        settingsButton.strokeColor = GamePalette.uiLight
        settingsButton.lineWidth = 3
        settingsButton.position = CGPoint(x: 0, y: -100)
        settingsButton.name = "settings_button"
        settingsButton.zPosition = 2

        settingsLabel.text = "SETTINGS"
        settingsLabel.fontSize = 17
        settingsLabel.fontColor = GamePalette.uiLight
        settingsLabel.verticalAlignmentMode = .center
        settingsLabel.position = CGPoint(x: 0, y: -5)
        settingsLabel.zPosition = 3
        settingsButton.addChild(settingsLabel)

        quitButton.fillColor = GamePalette.uiDark.withAlphaComponent(0.95)
        quitButton.strokeColor = GamePalette.uiLight
        quitButton.lineWidth = 3
        quitButton.position = CGPoint(x: 0, y: -148)
        quitButton.name = "quit_button"
        quitButton.zPosition = 2

        quitLabel.text = "QUIT"
        quitLabel.fontSize = 17
        quitLabel.fontColor = GamePalette.uiLight
        quitLabel.verticalAlignmentMode = .center
        quitLabel.position = CGPoint(x: 0, y: -5)
        quitLabel.zPosition = 3
        quitButton.addChild(quitLabel)

        setupPauseSettingsUI()
        pauseOverlay.zPosition = 500
        pauseOverlay.isHidden = true
        pauseOverlay.addChild(overlayDimmer)
        pauseOverlay.addChild(pausePanel)
        pauseOverlay.addChild(resumeButton)
        pauseOverlay.addChild(restartButton)
        pauseOverlay.addChild(skipButton)
        pauseOverlay.addChild(settingsButton)
        pauseOverlay.addChild(quitButton)
        pauseOverlay.addChild(pauseSettingsPanel)
    }

    private func setupPauseSettingsUI() {
        pauseSettingsPanel.fillColor = GamePalette.uiDark.withAlphaComponent(0.96)
        pauseSettingsPanel.strokeColor = GamePalette.uiLight
        pauseSettingsPanel.lineWidth = 4
        pauseSettingsPanel.position = CGPoint(x: 0, y: -6)
        pauseSettingsPanel.zPosition = 8
        pauseSettingsPanel.isHidden = true

        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = "SETTINGS"
        title.fontSize = 23
        title.fontColor = GamePalette.warning
        title.position = CGPoint(x: 0, y: 92)
        pauseSettingsPanel.addChild(title)

        let orientationTitle = SKLabelNode(fontNamed: "Menlo-Bold")
        orientationTitle.text = "ORIENTATION"
        orientationTitle.fontSize = 17
        orientationTitle.fontColor = GamePalette.uiLight
        orientationTitle.position = CGPoint(x: 0, y: 50)
        pauseSettingsPanel.addChild(orientationTitle)

        configurePauseSettingsOption(orientationFixedButton, label: orientationFixedLabel, text: "FIXED", darkText: false)
        configurePauseSettingsOption(orientationAutoButton, label: orientationAutoLabel, text: "AUTO", darkText: false)
        configurePauseSettingsOption(orientationAdjustableButton, label: orientationAdjustableLabel, text: "ADJUST", darkText: false)
        orientationFixedButton.name = "pause_orientation_fixed"
        orientationAutoButton.name = "pause_orientation_auto"
        orientationAdjustableButton.name = "pause_orientation_adjustable"
        pauseSettingsPanel.addChild(orientationFixedButton)
        pauseSettingsPanel.addChild(orientationAutoButton)
        pauseSettingsPanel.addChild(orientationAdjustableButton)

        let inputTitle = SKLabelNode(fontNamed: "Menlo-Bold")
        inputTitle.text = "INPUT"
        inputTitle.fontSize = 17
        inputTitle.fontColor = GamePalette.uiLight
        inputTitle.position = CGPoint(x: 0, y: -34)
        pauseSettingsPanel.addChild(inputTitle)

        configurePauseSettingsOption(inputGestureButton, label: inputGestureLabel, text: "GESTURES", darkText: false)
        configurePauseSettingsOption(inputButtonsButton, label: inputButtonsLabel, text: "BUTTONS", darkText: false)
        inputGestureButton.name = "pause_input_gesture"
        inputButtonsButton.name = "pause_input_buttons"
        pauseSettingsPanel.addChild(inputGestureButton)
        pauseSettingsPanel.addChild(inputButtonsButton)

        pauseSettingsDoneButton.fillColor = GamePalette.success.withAlphaComponent(0.92)
        pauseSettingsDoneButton.strokeColor = GamePalette.uiLight
        pauseSettingsDoneButton.lineWidth = 3
        pauseSettingsDoneButton.position = CGPoint(x: 0, y: -114)
        pauseSettingsDoneButton.name = "pause_settings_done_button"
        pauseSettingsPanel.addChild(pauseSettingsDoneButton)

        pauseSettingsDoneLabel.text = "DONE"
        pauseSettingsDoneLabel.fontSize = 16
        pauseSettingsDoneLabel.fontColor = GamePalette.uiDark
        pauseSettingsDoneLabel.verticalAlignmentMode = .center
        pauseSettingsDoneLabel.position = CGPoint(x: 0, y: -5)
        pauseSettingsDoneLabel.zPosition = 1
        pauseSettingsDoneButton.addChild(pauseSettingsDoneLabel)

        layoutPauseSettingsButtons()
        updatePauseSettingsUI()
    }

    private func configurePauseSettingsOption(_ button: SKShapeNode, label: SKLabelNode, text: String, darkText: Bool) {
        button.strokeColor = GamePalette.uiLight
        button.lineWidth = 3

        label.text = text
        label.fontSize = 14
        label.fontColor = darkText ? GamePalette.uiDark : GamePalette.uiLight
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: -4)
        label.zPosition = 1
        button.addChild(label)
    }

    private func layoutPauseSettingsButtons() {
        let orientationGap: CGFloat = 8
        let orientationWidth: CGFloat = 74
        let orientationCenters = centeredRowPositions(count: 3, itemWidth: orientationWidth, gap: orientationGap)
        let orientationSize = CGSize(width: orientationWidth, height: 34)
        applyRoundedRect(to: orientationFixedButton, size: orientationSize, cornerRadius: 10)
        applyRoundedRect(to: orientationAutoButton, size: orientationSize, cornerRadius: 10)
        applyRoundedRect(to: orientationAdjustableButton, size: orientationSize, cornerRadius: 10)
        orientationFixedButton.position = CGPoint(x: orientationCenters[0], y: 14)
        orientationAutoButton.position = CGPoint(x: orientationCenters[1], y: 14)
        orientationAdjustableButton.position = CGPoint(x: orientationCenters[2], y: 14)

        let inputGap: CGFloat = 12
        let inputWidth: CGFloat = 104
        let inputCenters = centeredRowPositions(count: 2, itemWidth: inputWidth, gap: inputGap)
        let inputSize = CGSize(width: inputWidth, height: 34)
        applyRoundedRect(to: inputGestureButton, size: inputSize, cornerRadius: 10)
        applyRoundedRect(to: inputButtonsButton, size: inputSize, cornerRadius: 10)
        inputGestureButton.position = CGPoint(x: inputCenters[0], y: -68)
        inputButtonsButton.position = CGPoint(x: inputCenters[1], y: -68)
    }

    private func centeredRowPositions(count: Int, itemWidth: CGFloat, gap: CGFloat) -> [CGFloat] {
        let totalWidth = itemWidth * CGFloat(count) + gap * CGFloat(max(0, count - 1))
        let startX = -totalWidth * 0.5 + itemWidth * 0.5
        return (0..<count).map { index in
            startX + CGFloat(index) * (itemWidth + gap)
        }
    }

    private func applyRoundedRect(to node: SKShapeNode, size: CGSize, cornerRadius: CGFloat) {
        node.path = CGPath(
            roundedRect: CGRect(
                x: -size.width * 0.5,
                y: -size.height * 0.5,
                width: size.width,
                height: size.height
            ),
            cornerWidth: cornerRadius,
            cornerHeight: cornerRadius,
            transform: nil
        )
    }

    private func updatePauseSettingsUI() {
        let showingBaseButtons = !pauseSettingsVisible
        resumeButton.isHidden = !showingBaseButtons
        restartButton.isHidden = !showingBaseButtons
        skipButton.isHidden = !showingBaseButtons
        settingsButton.isHidden = !showingBaseButtons
        quitButton.isHidden = !showingBaseButtons
        pauseSettingsPanel.isHidden = !pauseSettingsVisible

        stylePauseSettingsOption(orientationFixedButton, label: orientationFixedLabel, selected: settings.orientationMode == .fixed, selectedFill: GamePalette.surfPink)
        stylePauseSettingsOption(orientationAutoButton, label: orientationAutoLabel, selected: settings.orientationMode == .auto, selectedFill: GamePalette.surfPink)
        stylePauseSettingsOption(orientationAdjustableButton, label: orientationAdjustableLabel, selected: settings.orientationMode == .adjustable, selectedFill: GamePalette.surfPink)
        stylePauseSettingsOption(inputGestureButton, label: inputGestureLabel, selected: settings.inputMode == .gesture, selectedFill: GamePalette.success)
        stylePauseSettingsOption(inputButtonsButton, label: inputButtonsLabel, selected: settings.inputMode == .buttons, selectedFill: GamePalette.success)
    }

    private func stylePauseSettingsOption(_ button: SKShapeNode, label: SKLabelNode, selected: Bool, selectedFill: SKColor) {
        button.fillColor = (selected ? selectedFill : GamePalette.uiDark).withAlphaComponent(0.92)
        label.fontColor = selected ? GamePalette.uiDark : GamePalette.uiLight
    }

    private func setupManualFlipButton() {
        flipControlsButton.fillColor = GamePalette.surfPurple.withAlphaComponent(0.92)
        flipControlsButton.strokeColor = GamePalette.uiLight
        flipControlsButton.lineWidth = 3
        flipControlsButton.position = CGPoint(x: 0, y: -size.height * 0.5 + 34)
        flipControlsButton.name = "flip_controls_button"
        flipControlsButton.zPosition = 320

        flipControlsLabel.fontSize = 16
        flipControlsLabel.fontColor = GamePalette.uiLight
        flipControlsLabel.verticalAlignmentMode = .center
        flipControlsLabel.position = CGPoint(x: 0, y: -5)
        flipControlsLabel.zPosition = 1

        if flipControlsLabel.parent == nil {
            flipControlsButton.addChild(flipControlsLabel)
        }

        updateManualFlipButton()
    }

    private func updateManualFlipButton() {
        let shouldShow = settings.orientationMode == .adjustable
        flipControlsButton.isHidden = !shouldShow
        flipControlsButton.alpha = manualFlipAvailable ? 1.0 : 0.45
        flipControlsLabel.text = manualFlipAvailable
            ? (input.isControlsFlipped ? "LEFT - RIGHT" : "RIGHT - LEFT")
            : "LEFT - RIGHT"
    }

    private func togglePause() {
        guard !raceFinished else { return }

        if gameplayPaused {
            raceStateMachine.enter(pausedStateResumeType)
        } else {
            pausedStateResumeType = raceStateMachine.currentState.map { type(of: $0) } ?? CountdownState.self
            raceStateMachine.enter(PausedState.self)
        }
    }

    private func applySettingsToCurrentRace(resetManualFlip: Bool) {
        input.setInputMode(settings.inputMode)

        switch settings.orientationMode {
        case .fixed:
            manualFlipAvailable = false
            input.setControlsFlipped(false)
        case .auto:
            manualFlipAvailable = false
            input.setControlsFlipped(reachedBuoyGate)
        case .adjustable:
            manualFlipAvailable = reachedBuoyGate
            if resetManualFlip || !reachedBuoyGate {
                input.setControlsFlipped(false)
            }
        }

        updateManualFlipButton()
        updatePauseSettingsUI()
    }

    private func saveSettings() {
        GameSettingsStore.save(settings)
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

        if gameplayPaused && pauseSettingsVisible {
            if tappedNodes.contains(where: { $0.name == "pause_settings_done_button" || $0.parent?.name == "pause_settings_done_button" }) {
                pauseSettingsVisible = false
                updatePauseSettingsUI()
                return
            }

            if tappedNodes.contains(where: { $0.name == "pause_orientation_fixed" || $0.parent?.name == "pause_orientation_fixed" }) {
                settings.orientationMode = .fixed
                saveSettings()
                applySettingsToCurrentRace(resetManualFlip: false)
                return
            }

            if tappedNodes.contains(where: { $0.name == "pause_orientation_auto" || $0.parent?.name == "pause_orientation_auto" }) {
                settings.orientationMode = .auto
                saveSettings()
                applySettingsToCurrentRace(resetManualFlip: false)
                return
            }

            if tappedNodes.contains(where: { $0.name == "pause_orientation_adjustable" || $0.parent?.name == "pause_orientation_adjustable" }) {
                settings.orientationMode = .adjustable
                saveSettings()
                applySettingsToCurrentRace(resetManualFlip: false)
                return
            }

            if tappedNodes.contains(where: { $0.name == "pause_input_gesture" || $0.parent?.name == "pause_input_gesture" }) {
                settings.inputMode = .gesture
                saveSettings()
                applySettingsToCurrentRace(resetManualFlip: false)
                return
            }

            if tappedNodes.contains(where: { $0.name == "pause_input_buttons" || $0.parent?.name == "pause_input_buttons" }) {
                settings.inputMode = .buttons
                saveSettings()
                applySettingsToCurrentRace(resetManualFlip: false)
                return
            }

            return
        }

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

        if gameplayPaused && tappedNodes.contains(where: { $0.name == "settings_button" || $0.parent?.name == "settings_button" }) {
            pauseSettingsVisible = true
            updatePauseSettingsUI()
            return
        }

        if gameplayPaused && tappedNodes.contains(where: { $0.name == "quit_button" || $0.parent?.name == "quit_button" }) {
            let scene = MenuScene(size: size)
            scene.scaleMode = .resizeFill
            view?.presentScene(scene, transition: .fade(withDuration: 0.35))
            return
        }

        if !gameplayPaused && tappedNodes.contains(where: { $0.name == "flip_controls_button" || $0.parent?.name == "flip_controls_button" }) {
            guard settings.orientationMode == .adjustable else { return }
            guard manualFlipAvailable else { return }
            input.toggleControlsFlipped()
            updateManualFlipButton()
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
        scene.scaleMode = .resizeFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }

    private func configureRaceStateMachine() {
        raceStateMachine = GKStateMachine(states: [
            CountdownState(scene: self),
            RacingState(scene: self),
            PausedState(scene: self),
            FinishedState(scene: self)
        ])
    }

    private func enterCountdownState() {
        countdown = 3
        countdownElapsed = 0
        warningStatus = nil
        finishSummary = nil
        resultsPresentationQueued = false
        accumulator = 0
        pauseSettingsVisible = false
        pauseOverlay.isHidden = true
        updatePauseSettingsUI()
        input.setEnabled(false)
    }

    private func updateCountdownState(deltaTime seconds: TimeInterval) {
        accumulator = 0
        environmentTime += seconds
        currentWind = level.windVector(at: environmentTime)
        countdownElapsed += seconds
        warningStatus = nil

        if countdownElapsed >= 1.0 {
            AudioManager.shared.playStartBeep()
            countdownElapsed = 0
            countdown -= 1
            if countdown < 0 {
                raceStateMachine.enter(RacingState.self)
            }
        }
    }

    private func enterRacingState() {
        accumulator = 0
        pauseSettingsVisible = false
        pauseOverlay.isHidden = true
        updatePauseSettingsUI()
        input.setEnabled(true)
        warningStatus = nil
    }

    private func updateRacingState(deltaTime seconds: TimeInterval) {
        accumulator += seconds
        environmentTime += seconds
        currentWind = level.windVector(at: environmentTime)
        input.update(currentTime: currentFrameTime)

        while accumulator >= GameConstants.fixedDeltaTime {
            let previousPosition = physicsModel.state.position
            raceTime += TimeInterval(GameConstants.fixedDeltaTime)
            physicsModel.setEnvironment(current: level.waterCurrent, wind: currentWind)
            physicsModel.update(dt: GameConstants.fixedDeltaTime)
            physicsModel.constrainHorizontalPosition(to: horizontalPlayLimit)
            furthestCourseY = max(furthestCourseY, physicsModel.state.position.y)
            evaluateCourse(previousPosition: previousPosition)
            updatePenaltyStatus(dt: TimeInterval(GameConstants.fixedDeltaTime))
            accumulator -= GameConstants.fixedDeltaTime
        }
    }

    private func enterPausedState() {
        accumulator = 0
        pauseOverlay.isHidden = false
        updatePauseSettingsUI()
        input.setEnabled(false)
    }

    private func enterFinishedState() {
        accumulator = 0
        pauseSettingsVisible = false
        pauseOverlay.isHidden = true
        updatePauseSettingsUI()
        input.setEnabled(false)
        let finalTime = raceTime + penaltyTime
        let rank = HighScoreStore.record(time: finalTime, for: level)
        finishSummary = "FINISH \(HighScoreStore.formattedTime(finalTime))  #\(rank + 1)"
        resultsPresentationQueued = true
    }

    private final class CountdownState: GKState {
        unowned let scene: GameScene

        init(scene: GameScene) {
            self.scene = scene
        }

        override func didEnter(from previousState: GKState?) {
            scene.enterCountdownState()
        }

        override func update(deltaTime seconds: TimeInterval) {
            scene.updateCountdownState(deltaTime: seconds)
        }

        override func isValidNextState(_ stateClass: AnyClass) -> Bool {
            stateClass == RacingState.self || stateClass == PausedState.self
        }
    }

    private final class RacingState: GKState {
        unowned let scene: GameScene

        init(scene: GameScene) {
            self.scene = scene
        }

        override func didEnter(from previousState: GKState?) {
            scene.enterRacingState()
        }

        override func update(deltaTime seconds: TimeInterval) {
            scene.updateRacingState(deltaTime: seconds)
        }

        override func isValidNextState(_ stateClass: AnyClass) -> Bool {
            stateClass == PausedState.self || stateClass == FinishedState.self
        }
    }

    private final class PausedState: GKState {
        unowned let scene: GameScene

        init(scene: GameScene) {
            self.scene = scene
        }

        override func didEnter(from previousState: GKState?) {
            scene.enterPausedState()
        }

        override func isValidNextState(_ stateClass: AnyClass) -> Bool {
            stateClass == CountdownState.self || stateClass == RacingState.self
        }
    }

    private final class FinishedState: GKState {
        unowned let scene: GameScene

        init(scene: GameScene) {
            self.scene = scene
        }

        override func didEnter(from previousState: GKState?) {
            scene.enterFinishedState()
        }

        override func isValidNextState(_ stateClass: AnyClass) -> Bool {
            false
        }
    }
}
