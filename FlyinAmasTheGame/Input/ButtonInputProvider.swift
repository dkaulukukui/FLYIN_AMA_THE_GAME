import SpriteKit
import UIKit

final class ButtonInputProvider: SKNode, InputProvider {
    var onStroke: ((StrokeInput) -> Void)?
    var onPush: (() -> Void)?

    private class CooldownButton: SKSpriteNode {
        var nextReadyTime: TimeInterval = 0
        let cooldownDuration: TimeInterval
        let label = SKLabelNode(fontNamed: "Menlo-Bold")
        let fillNode = SKSpriteNode(color: GamePalette.success.withAlphaComponent(0.35), size: .zero)

        init(size: CGSize, title: String, cooldownDuration: TimeInterval, fillColor: UIColor) {
            self.cooldownDuration = cooldownDuration
            super.init(texture: nil, color: GamePalette.panelFill, size: size)
            isUserInteractionEnabled = false
            anchorPoint = CGPoint(x: 0.5, y: 0.5)
            label.text = title
            label.fontSize = 17
            label.fontColor = GamePalette.uiDark
            label.verticalAlignmentMode = .center
            label.zPosition = 2
            addChild(label)
            fillNode.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            fillNode.color = fillColor
            fillNode.zPosition = 1
            addChild(fillNode)
            colorBlendFactor = 1.0
            let border = SKShapeNode(rectOf: size, cornerRadius: 6)
            border.strokeColor = GamePalette.uiDark
            border.lineWidth = 3
            border.zPosition = 3
            addChild(border)
        }

        required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        func refresh(currentTime: TimeInterval) {
            let remaining = max(0, nextReadyTime - currentTime)
            let fraction = max(0, min(1, 1 - remaining / cooldownDuration))
            alpha = remaining > 0 ? 0.5 : 1.0
            fillNode.size = CGSize(width: size.width * fraction, height: size.height)
        }
    }

    private final class StrokeButton: CooldownButton {
        let strokeType: StrokeType
        let side: CanoeSide

        init(strokeType: StrokeType, side: CanoeSide, size: CGSize) {
            self.strokeType = strokeType
            self.side = side
            let fillColor = strokeType == .poke ? GamePalette.danger.withAlphaComponent(0.45) : GamePalette.success.withAlphaComponent(0.35)
            super.init(size: size, title: strokeType.buttonTitle, cooldownDuration: strokeType.cooldown, fillColor: fillColor)
        }

        required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    }

    private final class PushButton: CooldownButton {
        init() {
            super.init(
                size: CGSize(width: 72, height: 36),
                title: "PUSH",
                cooldownDuration: GameConstants.pushCooldown,
                fillColor: GamePalette.sunOrange.withAlphaComponent(0.45)
            )
            label.fontSize = 14
        }

        required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    }

    private final class SidePanel: SKNode {
        let side: CanoeSide
        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        let background = SKShapeNode(rectOf: CGSize(width: 140, height: 202), cornerRadius: 10)
        var buttons: [StrokeButton] = []

        init(side: CanoeSide) {
            self.side = side
            super.init()
            background.fillColor = GamePalette.uiDark.withAlphaComponent(0.28)
            background.strokeColor = GamePalette.uiLight
            background.lineWidth = 3
            background.zPosition = -1
            addChild(background)

            title.text = side == .left ? "LEFT" : "RIGHT"
            title.fontSize = 16
            title.fontColor = GamePalette.uiLight
            title.verticalAlignmentMode = .center
            addChild(title)
        }

        required init?(coder aDecoder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
    }

    private var enabled = true
    private var buttons: [StrokeButton] = []
    private var cooldownButtons: [CooldownButton] = []
    private var activePokeTouches: [ObjectIdentifier: StrokeButton] = [:]
    private let leftPanel = SidePanel(side: .left)
    private let rightPanel = SidePanel(side: .right)
    private let pushButton = PushButton()

    override init() {
        super.init()
        isUserInteractionEnabled = true
        zPosition = 300
        setupButtons()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupButtons() {
        addChild(leftPanel)
        addChild(rightPanel)
        addChild(pushButton)

        let types: [StrokeType] = [.regular, .jStroke, .poke]
        let panels: [SidePanel] = [leftPanel, rightPanel]

        for panel in panels {
            for (index, type) in types.enumerated() {
                let button = StrokeButton(strokeType: type, side: panel.side, size: CGSize(width: 118, height: 40))
                button.position = CGPoint(x: 0, y: 32 - CGFloat(index * 52))
                panel.addChild(button)
                panel.buttons.append(button)
                buttons.append(button)
                cooldownButtons.append(button)
            }
        }
        cooldownButtons.append(pushButton)
    }

    func layout(in size: CGSize) {
        // Camera children are positioned around the viewport center, so a large
        // negative y offset moves the panels toward the bottom edge of the screen.
        position = CGPoint(x: 0, y: -size.height * 0.5 + 126)
        let sideOffset = min(size.width * 0.32, size.width * 0.5 - 84)
        leftPanel.position = CGPoint(x: -sideOffset, y: 0)
        rightPanel.position = CGPoint(x: sideOffset, y: 0)
        leftPanel.title.position = CGPoint(x: 0, y: 84)
        rightPanel.title.position = CGPoint(x: 0, y: 84)
        pushButton.position = CGPoint(x: 0, y: -83)
    }

    func setEnabled(_ enabled: Bool) {
        self.enabled = enabled
        alpha = enabled ? 1.0 : 0.55
    }

    func update(currentTime: TimeInterval) {
        cooldownButtons.forEach { $0.refresh(currentTime: currentTime) }

        for button in activePokeTouches.values {
            guard currentTime >= button.nextReadyTime else { continue }
            trigger(button: button, now: currentTime)
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard enabled else { return }

        let now = CACurrentMediaTime()
        for touch in touches {
            let id = ObjectIdentifier(touch)
            if let pushButton = pushButton(at: touch.location(in: self)) {
                trigger(pushButton: pushButton, now: now)
                continue
            }
            guard let button = button(at: touch.location(in: self)) else { continue }
            trigger(button: button, now: now)
            if button.strokeType == .poke {
                activePokeTouches[id] = button
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard enabled else { return }

        let now = CACurrentMediaTime()
        for touch in touches {
            let id = ObjectIdentifier(touch)
            let hoveredButton = button(at: touch.location(in: self))

            if let activeButton = activePokeTouches[id], hoveredButton !== activeButton {
                activePokeTouches.removeValue(forKey: id)
            }

            if let hoveredButton, hoveredButton.strokeType == .poke {
                if activePokeTouches[id] !== hoveredButton {
                    activePokeTouches[id] = hoveredButton
                    trigger(button: hoveredButton, now: now)
                }
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        clearTouches(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        clearTouches(touches)
    }

    private func button(at point: CGPoint) -> StrokeButton? {
        for node in nodes(at: point) {
            if let button = node as? StrokeButton ?? node.parent as? StrokeButton {
                return button
            }
        }
        return nil
    }

    private func pushButton(at point: CGPoint) -> PushButton? {
        for node in nodes(at: point) {
            if let button = node as? PushButton ?? node.parent as? PushButton {
                return button
            }
        }
        return nil
    }

    private func trigger(button: StrokeButton, now: TimeInterval) {
        guard now >= button.nextReadyTime else { return }
        button.nextReadyTime = now + button.strokeType.cooldown
        button.run(.sequence([.scale(to: 0.92, duration: 0.04), .scale(to: 1.0, duration: 0.06)]))
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        onStroke?(StrokeInput(type: button.strokeType, side: button.side, timestamp: now))
    }

    private func trigger(pushButton: PushButton, now: TimeInterval) {
        guard now >= pushButton.nextReadyTime else { return }
        pushButton.nextReadyTime = now + GameConstants.pushCooldown
        pushButton.run(.sequence([.scale(to: 0.92, duration: 0.04), .scale(to: 1.0, duration: 0.06)]))
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        onPush?()
    }

    private func clearTouches(_ touches: Set<UITouch>) {
        for touch in touches {
            activePokeTouches.removeValue(forKey: ObjectIdentifier(touch))
        }
    }
}

private extension StrokeType {
    var buttonTitle: String {
        switch self {
        case .regular:
            return "Paddle"
        case .jStroke:
            return "J-Stroke"
        case .poke:
            return "Poke"
        }
    }
}
