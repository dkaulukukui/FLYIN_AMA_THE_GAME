import SpriteKit
import UIKit

final class ButtonInputProvider: SKNode, InputProvider {
    var onStroke: ((StrokeInput) -> Void)?
    var onPush: (() -> Void)?

    private enum TouchState {
        case undecided
        case holdingPoke(nextReadyTime: TimeInterval)
        case consumed
    }

    private enum ControlButtonTarget {
        case leftPaddle
        case leftJStroke
        case leftPoke
        case rightPaddle
        case rightJStroke
        case rightPoke
        case push

        var strokeType: StrokeType? {
            switch self {
            case .leftPaddle, .rightPaddle:
                return .regular
            case .leftJStroke, .rightJStroke:
                return .jStroke
            case .leftPoke, .rightPoke:
                return .poke
            case .push:
                return nil
            }
        }

        var displaySide: CanoeSide? {
            switch self {
            case .leftPaddle, .leftJStroke, .leftPoke:
                return .left
            case .rightPaddle, .rightJStroke, .rightPoke:
                return .right
            case .push:
                return nil
            }
        }
    }

    private struct ActiveTouch {
        var startLocation: CGPoint
        var currentLocation: CGPoint
        var startTime: TimeInterval
        var side: CanoeSide?
        var buttonTarget: ControlButtonTarget?
        var state: TouchState
    }

    private let buttonControlsRoot = SKNode()
    private let leftPanel = SKShapeNode(rectOf: CGSize(width: 120, height: 138), cornerRadius: 12)
    private let rightPanel = SKShapeNode(rectOf: CGSize(width: 120, height: 138), cornerRadius: 12)
    private let leftPaddleButton = SKShapeNode(rectOf: CGSize(width: 94, height: 28), cornerRadius: 8)
    private let leftJStrokeButton = SKShapeNode(rectOf: CGSize(width: 94, height: 28), cornerRadius: 8)
    private let leftPokeButton = SKShapeNode(rectOf: CGSize(width: 94, height: 28), cornerRadius: 8)
    private let rightPaddleButton = SKShapeNode(rectOf: CGSize(width: 94, height: 28), cornerRadius: 8)
    private let rightJStrokeButton = SKShapeNode(rectOf: CGSize(width: 94, height: 28), cornerRadius: 8)
    private let rightPokeButton = SKShapeNode(rectOf: CGSize(width: 94, height: 28), cornerRadius: 8)
    private let pushButton = SKShapeNode(rectOf: CGSize(width: 86, height: 36), cornerRadius: 10)

    private var enabled = true
    private var inputMode: ControlInputMode = .gesture
    private var sceneSize: CGSize = .zero
    private var canoeScreenPosition: CGPoint = .zero
    private var activeTouches: [ObjectIdentifier: ActiveTouch] = [:]
    private var strokeReadyTimes: [String: TimeInterval] = [:]
    private var pushReadyTime: TimeInterval = 0
    private var controlsFlipped = false

    private let gestureSideInset: CGFloat = 28
    private let gestureBandHeight: CGFloat = 228
    private let holdDelay: TimeInterval = 0.34
    private let tapMovementTolerance: CGFloat = 18
    private let swipeThreshold: CGFloat = 40
    private let pushSwipeThreshold: CGFloat = 56
    private let holdMovementTolerance: CGFloat = 18

    var isControlsFlipped: Bool { controlsFlipped }

    override init() {
        super.init()
        zPosition = 300
        isUserInteractionEnabled = false
        setupButtonControls()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func layout(in size: CGSize) {
        sceneSize = size
        position = .zero
        canoeScreenPosition = CGPoint(x: 0, y: -size.height / 6.0)
        layoutButtonControls()
    }

    func setInputMode(_ mode: ControlInputMode) {
        guard inputMode != mode else { return }
        inputMode = mode
        activeTouches.removeAll()
        updateInputPresentation()
    }

    func setEnabled(_ enabled: Bool) {
        self.enabled = enabled
        alpha = enabled ? 1.0 : 0.55
        if !enabled {
            activeTouches.removeAll()
        }
    }

    func setControlsFlipped(_ flipped: Bool) {
        guard controlsFlipped != flipped else { return }
        controlsFlipped = flipped
        activeTouches.removeAll()
    }

    func toggleControlsFlipped() {
        setControlsFlipped(!controlsFlipped)
    }

    func update(currentTime: TimeInterval) {
        guard enabled else { return }

        switch inputMode {
        case .gesture:
            updateGestureTouches(currentTime: currentTime)
        case .buttons:
            updateButtonTouches(currentTime: currentTime)
        }
    }

    func handleTouchesBegan(_ touches: Set<UITouch>, in node: SKNode) {
        guard enabled else { return }

        let now = CACurrentMediaTime()
        switch inputMode {
        case .gesture:
            for touch in touches {
                let location = touch.location(in: node)
                activeTouches[ObjectIdentifier(touch)] = ActiveTouch(
                    startLocation: location,
                    currentLocation: location,
                    startTime: now,
                    side: gestureSide(for: location),
                    buttonTarget: nil,
                    state: .undecided
                )
            }

        case .buttons:
            for touch in touches {
                let location = touch.location(in: node)
                guard let target = controlButtonTarget(at: location) else { continue }

                let state: TouchState
                switch target {
                case .push:
                    guard triggerPush(now: now) else { continue }
                    state = .consumed

                default:
                    guard let type = target.strokeType, let displaySide = target.displaySide else { continue }
                    guard triggerStroke(type, displaySide: displaySide, now: now) else { continue }
                    if type == .poke {
                        state = .holdingPoke(nextReadyTime: now + StrokeType.poke.cooldown)
                    } else {
                        state = .consumed
                    }
                }

                activeTouches[ObjectIdentifier(touch)] = ActiveTouch(
                    startLocation: location,
                    currentLocation: location,
                    startTime: now,
                    side: target.displaySide,
                    buttonTarget: target,
                    state: state
                )
            }
        }
    }

    func handleTouchesMoved(_ touches: Set<UITouch>, in node: SKNode) {
        guard enabled else { return }

        let now = CACurrentMediaTime()
        for touch in touches {
            let id = ObjectIdentifier(touch)
            guard var activeTouch = activeTouches[id] else { continue }

            activeTouch.currentLocation = touch.location(in: node)

            switch inputMode {
            case .gesture:
                switch activeTouch.state {
                case .undecided:
                    let translation = CGVector(
                        dx: activeTouch.currentLocation.x - activeTouch.startLocation.x,
                        dy: activeTouch.currentLocation.y - activeTouch.startLocation.y
                    )

                    if isPushSwipe(translation: translation, startLocation: activeTouch.startLocation) {
                        if triggerPush(now: now) {
                            activeTouch.state = .consumed
                        }
                    } else if let displaySide = activeTouch.side, isJStrokeSwipe(translation: translation, side: displaySide) {
                        if triggerStroke(.jStroke, displaySide: displaySide, now: now) {
                            activeTouch.state = .consumed
                        }
                    }

                case .holdingPoke, .consumed:
                    break
                }

            case .buttons:
                break
            }

            activeTouches[id] = activeTouch
        }
    }

    func handleTouchesCancelled(_ touches: Set<UITouch>) {
        clearTouches(touches)
    }

    @discardableResult
    func handleTouchesEnded(_ touches: Set<UITouch>, in node: SKNode) -> Bool {
        guard enabled else {
            clearTouches(touches)
            return false
        }

        switch inputMode {
        case .gesture:
            return handleGestureTouchesEnded(touches, in: node)
        case .buttons:
            return handleButtonTouchesEnded(touches)
        }
    }

    private func updateGestureTouches(currentTime: TimeInterval) {
        for id in activeTouches.keys.sorted(by: { "\($0)" < "\($1)" }) {
            guard var touch = activeTouches[id] else { continue }

            switch touch.state {
            case .undecided:
                guard let displaySide = touch.side else { continue }
                let movement = distance(from: touch.startLocation, to: touch.currentLocation)
                guard movement <= holdMovementTolerance else { continue }
                guard currentTime - touch.startTime >= holdDelay else { continue }
                guard triggerStroke(.poke, displaySide: displaySide, now: currentTime) else { continue }
                touch.state = .holdingPoke(nextReadyTime: currentTime + StrokeType.poke.cooldown)
                activeTouches[id] = touch

            case .holdingPoke(let nextReadyTime):
                guard let displaySide = touch.side else { continue }
                let movement = distance(from: touch.startLocation, to: touch.currentLocation)
                guard movement <= holdMovementTolerance else {
                    activeTouches.removeValue(forKey: id)
                    continue
                }
                guard currentTime >= nextReadyTime else { continue }
                guard triggerStroke(.poke, displaySide: displaySide, now: currentTime) else { continue }
                touch.state = .holdingPoke(nextReadyTime: currentTime + StrokeType.poke.cooldown)
                activeTouches[id] = touch

            case .consumed:
                break
            }
        }
    }

    private func updateButtonTouches(currentTime: TimeInterval) {
        for id in activeTouches.keys.sorted(by: { "\($0)" < "\($1)" }) {
            guard var touch = activeTouches[id] else { continue }

            switch touch.state {
            case .holdingPoke(let nextReadyTime):
                guard let target = touch.buttonTarget,
                      let displaySide = target.displaySide,
                      target.strokeType == .poke else { continue }
                guard controlButtonContains(touch.currentLocation, target: target) else {
                    activeTouches.removeValue(forKey: id)
                    continue
                }
                guard currentTime >= nextReadyTime else { continue }
                guard triggerStroke(.poke, displaySide: displaySide, now: currentTime) else { continue }
                touch.state = .holdingPoke(nextReadyTime: currentTime + StrokeType.poke.cooldown)
                activeTouches[id] = touch

            case .undecided, .consumed:
                break
            }
        }
    }

    private func handleGestureTouchesEnded(_ touches: Set<UITouch>, in node: SKNode) -> Bool {
        let now = CACurrentMediaTime()
        var consumedAny = false

        for touch in touches {
            let id = ObjectIdentifier(touch)
            guard let activeTouch = activeTouches.removeValue(forKey: id) else { continue }

            switch activeTouch.state {
            case .undecided:
                let endLocation = touch.location(in: node)
                let duration = now - activeTouch.startTime
                let movement = distance(from: activeTouch.startLocation, to: endLocation)
                let paddleSide = paddleSide(for: activeTouch.startLocation) ?? paddleSide(for: endLocation)

                if duration <= 0.24,
                   movement <= tapMovementTolerance,
                   let paddleSide,
                   triggerStroke(.regular, displaySide: paddleSide, now: now) {
                    consumedAny = true
                }

            case .holdingPoke, .consumed:
                consumedAny = true
            }
        }

        return consumedAny
    }

    private func handleButtonTouchesEnded(_ touches: Set<UITouch>) -> Bool {
        var consumedAny = false

        for touch in touches {
            let id = ObjectIdentifier(touch)
            if activeTouches.removeValue(forKey: id) != nil {
                consumedAny = true
            }
        }

        return consumedAny
    }

    private func triggerStroke(_ type: StrokeType, displaySide: CanoeSide, now: TimeInterval) -> Bool {
        let actualSide = mappedStrokeSide(for: displaySide)
        let key = "\(actualSide.rawValue)_\(type.rawValue)"
        guard now >= (strokeReadyTimes[key] ?? 0) else { return false }

        strokeReadyTimes[key] = now + type.cooldown
        flashIndicator(for: type, side: displaySide)
        let generator = UIImpactFeedbackGenerator(style: type == .poke ? .medium : .light)
        generator.impactOccurred()
        onStroke?(StrokeInput(type: type, side: actualSide, timestamp: now))
        return true
    }

    private func triggerPush(now: TimeInterval) -> Bool {
        guard now >= pushReadyTime else { return false }

        pushReadyTime = now + GameConstants.pushCooldown
        flashPushIndicator()
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.impactOccurred()
        onPush?()
        return true
    }

    private func flashIndicator(for type: StrokeType, side: CanoeSide) {
        let point = indicatorPoint(for: type, side: side)
        let color = indicatorColor(for: type)
        let bubble = makeIndicatorBubble(text: indicatorTitle(for: type), color: color)
        bubble.position = point
        addChild(bubble)
        bubble.run(.sequence([
            .group([
                .moveBy(x: 0, y: 22, duration: 0.32),
                .fadeOut(withDuration: 0.32),
                .scale(to: 1.08, duration: 0.32)
            ]),
            .removeFromParent()
        ]))
    }

    private func flashPushIndicator() {
        let bubble = makeIndicatorBubble(text: "PUSH", color: GamePalette.sunOrange)
        bubble.position = CGPoint(x: 0, y: canoeScreenPosition.y - 70)
        addChild(bubble)
        bubble.run(.sequence([
            .group([
                .moveBy(x: 0, y: 28, duration: 0.40),
                .fadeOut(withDuration: 0.40),
                .scale(to: 1.12, duration: 0.40)
            ]),
            .removeFromParent()
        ]))
    }

    private func makeIndicatorBubble(text: String, color: SKColor) -> SKNode {
        let container = SKNode()
        let background = SKShapeNode(rectOf: CGSize(width: 86, height: 28), cornerRadius: 8)
        background.fillColor = color.withAlphaComponent(0.92)
        background.strokeColor = GamePalette.uiLight
        background.lineWidth = 3
        container.addChild(background)

        let label = SKLabelNode(fontNamed: "Menlo-Bold")
        label.text = text
        label.fontSize = 14
        label.fontColor = typeNeedsDarkLabel(text) ? GamePalette.uiDark : GamePalette.uiLight
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: -4)
        label.zPosition = 1
        container.addChild(label)
        return container
    }

    private func typeNeedsDarkLabel(_ text: String) -> Bool {
        text == "J" || text == "PUSH"
    }

    private func indicatorPoint(for type: StrokeType, side: CanoeSide) -> CGPoint {
        let sideX: CGFloat = side == .left ? -86 : 86
        let baseY = canoeScreenPosition.y

        switch type {
        case .regular:
            return CGPoint(x: sideX, y: baseY + 18)
        case .jStroke:
            return CGPoint(x: sideX, y: baseY + 56)
        case .poke:
            return CGPoint(x: sideX, y: baseY - 18)
        }
    }

    private func indicatorTitle(for type: StrokeType) -> String {
        switch type {
        case .regular:
            return "PADDLE"
        case .jStroke:
            return "J"
        case .poke:
            return "POKE"
        }
    }

    private func indicatorColor(for type: StrokeType) -> SKColor {
        switch type {
        case .regular:
            return GamePalette.success
        case .jStroke:
            return GamePalette.warning
        case .poke:
            return GamePalette.danger
        }
    }

    private func setupButtonControls() {
        addChild(buttonControlsRoot)

        configurePanel(leftPanel)
        configurePanel(rightPanel)
        buttonControlsRoot.addChild(leftPanel)
        buttonControlsRoot.addChild(rightPanel)

        configureStrokeButton(leftPaddleButton, title: "PADDLE", fillColor: GamePalette.success)
        configureStrokeButton(leftJStrokeButton, title: "J-STROKE", fillColor: GamePalette.warning)
        configureStrokeButton(leftPokeButton, title: "POKE", fillColor: GamePalette.danger)
        configureStrokeButton(rightPaddleButton, title: "PADDLE", fillColor: GamePalette.success)
        configureStrokeButton(rightJStrokeButton, title: "J-STROKE", fillColor: GamePalette.warning)
        configureStrokeButton(rightPokeButton, title: "POKE", fillColor: GamePalette.danger)
        configureStrokeButton(pushButton, title: "PUSH", fillColor: GamePalette.sunOrange)

        leftPanel.addChild(leftPaddleButton)
        leftPanel.addChild(leftJStrokeButton)
        leftPanel.addChild(leftPokeButton)
        rightPanel.addChild(rightPaddleButton)
        rightPanel.addChild(rightJStrokeButton)
        rightPanel.addChild(rightPokeButton)
        buttonControlsRoot.addChild(pushButton)

        leftPaddleButton.position = CGPoint(x: 0, y: 34)
        leftJStrokeButton.position = CGPoint(x: 0, y: 0)
        leftPokeButton.position = CGPoint(x: 0, y: -34)
        rightPaddleButton.position = CGPoint(x: 0, y: 34)
        rightJStrokeButton.position = CGPoint(x: 0, y: 0)
        rightPokeButton.position = CGPoint(x: 0, y: -34)

        updateInputPresentation()
    }

    private func configurePanel(_ panel: SKShapeNode) {
        panel.fillColor = GamePalette.uiDark.withAlphaComponent(0.76)
        panel.strokeColor = GamePalette.uiLight
        panel.lineWidth = 3
    }

    private func configureStrokeButton(_ button: SKShapeNode, title: String, fillColor: SKColor) {
        button.fillColor = fillColor.withAlphaComponent(0.93)
        button.strokeColor = GamePalette.uiLight
        button.lineWidth = 2.5

        let label = SKLabelNode(fontNamed: "Menlo-Bold")
        label.text = title
        label.fontSize = title == "J-STROKE" ? 14 : 15
        label.fontColor = typeNeedsDarkLabel(title) ? GamePalette.uiDark : GamePalette.uiLight
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: -4)
        label.zPosition = 1
        button.addChild(label)
    }

    private func layoutButtonControls() {
        let bankCenterY = -sceneSize.height * 0.5 + 202
        let panelInset: CGFloat = 82

        leftPanel.position = CGPoint(x: -sceneSize.width * 0.5 + panelInset, y: bankCenterY)
        rightPanel.position = CGPoint(x: sceneSize.width * 0.5 - panelInset, y: bankCenterY)
        pushButton.position = CGPoint(x: 0, y: bankCenterY - 51)
    }

    private func updateInputPresentation() {
        buttonControlsRoot.isHidden = inputMode != .buttons
    }

    private func controlButtonTarget(at location: CGPoint) -> ControlButtonTarget? {
        if leftPaddleButton.contains(convert(location, to: leftPaddleButton.parent!)) { return .leftPaddle }
        if leftJStrokeButton.contains(convert(location, to: leftJStrokeButton.parent!)) { return .leftJStroke }
        if leftPokeButton.contains(convert(location, to: leftPokeButton.parent!)) { return .leftPoke }
        if rightPaddleButton.contains(convert(location, to: rightPaddleButton.parent!)) { return .rightPaddle }
        if rightJStrokeButton.contains(convert(location, to: rightJStrokeButton.parent!)) { return .rightJStroke }
        if rightPokeButton.contains(convert(location, to: rightPokeButton.parent!)) { return .rightPoke }
        if pushButton.contains(convert(location, to: pushButton.parent!)) { return .push }
        return nil
    }

    private func controlButtonContains(_ location: CGPoint, target: ControlButtonTarget) -> Bool {
        switch target {
        case .leftPaddle:
            return leftPaddleButton.contains(convert(location, to: leftPaddleButton.parent!))
        case .leftJStroke:
            return leftJStrokeButton.contains(convert(location, to: leftJStrokeButton.parent!))
        case .leftPoke:
            return leftPokeButton.contains(convert(location, to: leftPokeButton.parent!))
        case .rightPaddle:
            return rightPaddleButton.contains(convert(location, to: rightPaddleButton.parent!))
        case .rightJStroke:
            return rightJStrokeButton.contains(convert(location, to: rightJStrokeButton.parent!))
        case .rightPoke:
            return rightPokeButton.contains(convert(location, to: rightPokeButton.parent!))
        case .push:
            return pushButton.contains(convert(location, to: pushButton.parent!))
        }
    }

    private func gestureSide(for location: CGPoint) -> CanoeSide? {
        guard gestureBandRect.contains(location) else { return nil }
        if location.x <= -gestureSideInset { return .left }
        if location.x >= gestureSideInset { return .right }
        return nil
    }

    private func paddleSide(for location: CGPoint) -> CanoeSide? {
        guard paddleGestureRect.contains(location) else { return nil }
        if location.x < 0 { return .left }
        if location.x > 0 { return .right }
        return nil
    }

    private func mappedStrokeSide(for displaySide: CanoeSide) -> CanoeSide {
        guard controlsFlipped else { return displaySide }
        return displaySide == .left ? .right : .left
    }

    private func isJStrokeSwipe(translation: CGVector, side: CanoeSide) -> Bool {
        guard abs(translation.dx) > abs(translation.dy) * 1.2 else { return false }
        switch side {
        case .left:
            return translation.dx >= swipeThreshold
        case .right:
            return translation.dx <= -swipeThreshold
        }
    }

    private func isPushSwipe(translation: CGVector, startLocation: CGPoint) -> Bool {
        guard pushStartRect.contains(startLocation) else { return false }
        return translation.dy >= pushSwipeThreshold && abs(translation.dy) > abs(translation.dx) * 1.3
    }

    private var gestureBandRect: CGRect {
        CGRect(
            x: -sceneSize.width * 0.5,
            y: canoeScreenPosition.y - gestureBandHeight * 0.5,
            width: sceneSize.width,
            height: gestureBandHeight
        )
    }

    private var paddleGestureRect: CGRect {
        CGRect(
            x: -sceneSize.width * 0.5,
            y: -sceneSize.height * 0.5,
            width: sceneSize.width,
            height: sceneSize.height * (2.0 / 3.0)
        )
    }

    private var pushStartRect: CGRect {
        CGRect(
            x: -72,
            y: canoeScreenPosition.y - 150,
            width: 144,
            height: 116
        )
    }

    private func distance(from a: CGPoint, to b: CGPoint) -> CGFloat {
        hypot(b.x - a.x, b.y - a.y)
    }

    private func clearTouches(_ touches: Set<UITouch>) {
        for touch in touches {
            activeTouches.removeValue(forKey: ObjectIdentifier(touch))
        }
    }
}
