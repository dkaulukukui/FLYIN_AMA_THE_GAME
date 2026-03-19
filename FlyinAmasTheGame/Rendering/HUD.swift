import SpriteKit

final class HUD: SKNode {
    private let speedBar = SKSpriteNode(color: GamePalette.success, size: CGSize(width: 4, height: 14))
    private let speedFrame = SKShapeNode(rectOf: CGSize(width: 144, height: 44), cornerRadius: 8)
    private let currentFrame = SKShapeNode(rectOf: CGSize(width: 144, height: 42), cornerRadius: 8)
    private let windFrame = SKShapeNode(rectOf: CGSize(width: 144, height: 42), cornerRadius: 8)
    private let timerFrame = SKShapeNode(rectOf: CGSize(width: 152, height: 62), cornerRadius: 8)
    private let speedTitleLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let currentTitleLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let windTitleLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let currentArrow = SKShapeNode()
    private let windArrow = SKShapeNode()
    private let timerTitleLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let timerLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let penaltyLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let statusLabel = SKLabelNode(fontNamed: "Menlo-Bold")

    override init() {
        super.init()
        zPosition = 200
        setup()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setup() {
        speedFrame.strokeColor = GamePalette.uiLight
        speedFrame.fillColor = GamePalette.uiDark.withAlphaComponent(0.82)
        speedFrame.lineWidth = 3
        speedFrame.position = CGPoint(x: -116, y: 18)
        addChild(speedFrame)

        speedBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        speedBar.position = CGPoint(x: -180, y: 8)
        addChild(speedBar)

        speedTitleLabel.fontSize = 13
        speedTitleLabel.fontColor = GamePalette.warning
        speedTitleLabel.horizontalAlignmentMode = .left
        speedTitleLabel.position = CGPoint(x: -180, y: 24)
        speedTitleLabel.text = "SPEED"
        addChild(speedTitleLabel)

        setupEnvironmentFrame(currentFrame, position: CGPoint(x: -116, y: -32))
        setupEnvironmentFrame(windFrame, position: CGPoint(x: -116, y: -80))

        setupEnvironmentLabel(currentTitleLabel, text: "CURRENT", position: CGPoint(x: -180, y: -22))
        setupEnvironmentLabel(windTitleLabel, text: "WIND", position: CGPoint(x: -180, y: -70))

        setupArrow(currentArrow, position: CGPoint(x: -116, y: -32))
        setupArrow(windArrow, position: CGPoint(x: -116, y: -80))

        timerFrame.strokeColor = GamePalette.uiLight
        timerFrame.fillColor = GamePalette.uiDark.withAlphaComponent(0.82)
        timerFrame.lineWidth = 3
        timerFrame.position = CGPoint(x: 124, y: 9)
        addChild(timerFrame)

        timerTitleLabel.fontSize = 13
        timerTitleLabel.fontColor = GamePalette.warning
        timerTitleLabel.position = CGPoint(x: 124, y: 20)
        timerTitleLabel.text = "RACE TIME"
        addChild(timerTitleLabel)

        timerLabel.fontSize = 21
        timerLabel.fontColor = GamePalette.uiLight
        timerLabel.position = CGPoint(x: 124, y: 3)
        addChild(timerLabel)

        penaltyLabel.fontSize = 12
        penaltyLabel.fontColor = GamePalette.warning
        penaltyLabel.position = CGPoint(x: 124, y: -13)
        addChild(penaltyLabel)

        statusLabel.fontSize = 19
        statusLabel.fontColor = GamePalette.surfPink
        statusLabel.position = CGPoint(x: 0, y: -120)
        addChild(statusLabel)
    }

    func layout(in size: CGSize) {
        position = CGPoint(x: 0, y: size.height * 0.5 - 104)
    }

    func update(
        speed: CGFloat,
        heading: CGFloat,
        elapsed: TimeInterval,
        penalties: TimeInterval,
        lastStroke: StrokeInput?,
        current: CGVector,
        wind: CGVector,
        status: String?
    ) {
        speedBar.size.width = max(4, min(116, speed / GameConstants.maximumSpeed * 116))

        timerLabel.text = Self.formatTime(elapsed)
        penaltyLabel.text = penalties > 0 ? "Penalty +\(String(format: "%.1f", penalties))s" : "Penalty +0.0s"
        updateArrow(currentArrow, with: current)
        updateArrow(windArrow, with: wind)
        statusLabel.text = status
    }

    private func setupEnvironmentFrame(_ frame: SKShapeNode, position: CGPoint) {
        frame.strokeColor = GamePalette.uiLight
        frame.fillColor = GamePalette.uiDark.withAlphaComponent(0.82)
        frame.lineWidth = 3
        frame.position = position
        addChild(frame)
    }

    private func setupEnvironmentLabel(_ label: SKLabelNode, text: String, position: CGPoint) {
        label.fontSize = 12
        label.fontColor = GamePalette.warning
        label.horizontalAlignmentMode = .left
        label.verticalAlignmentMode = .center
        label.position = position
        label.text = text
        addChild(label)
    }

    private func setupArrow(_ arrow: SKShapeNode, position: CGPoint) {
        arrow.path = Self.arrowPath()
        arrow.lineJoin = .round
        arrow.lineCap = .round
        arrow.lineWidth = 2.5
        arrow.position = position
        arrow.strokeColor = GamePalette.oceanB
        arrow.fillColor = GamePalette.oceanB
        addChild(arrow)
    }

    private func updateArrow(_ arrow: SKShapeNode, with vector: CGVector) {
        let magnitude = hypot(vector.dx, vector.dy)
        let knots = magnitude / GameConstants.environmentUnitsPerKnot
        let displayAngle = magnitude > 0.0001 ? atan2(vector.dy, vector.dx) : .pi / 2
        let scale = Self.arrowScale(forKnots: knots)
        let color = Self.arrowColor(forKnots: knots)

        arrow.zRotation = displayAngle
        arrow.setScale(scale)
        arrow.strokeColor = color
        arrow.fillColor = color
        arrow.alpha = 0.55 + min(0.45, knots / 30.0 * 0.45)
    }

    private static func formatTime(_ value: TimeInterval) -> String {
        let total = Int(value)
        let minutes = total / 60
        let seconds = total % 60
        let hundredths = Int((value - floor(value)) * 100)
        return String(format: "%02d:%02d.%02d", minutes, seconds, hundredths)
    }

    private static func arrowScale(forKnots knots: CGFloat) -> CGFloat {
        let clamped = min(max(knots, 0), 30)
        return 0.30 + (clamped / 30.0) * 1.00
    }

    private static func arrowColor(forKnots knots: CGFloat) -> SKColor {
        let clamped = min(max(knots, 0), 30)
        switch clamped {
        case ..<10:
            return interpolateColor(from: GamePalette.oceanB, to: GamePalette.success, fraction: clamped / 10.0)
        case ..<20:
            return interpolateColor(from: GamePalette.success, to: GamePalette.warning, fraction: (clamped - 10.0) / 10.0)
        default:
            return interpolateColor(from: GamePalette.warning, to: GamePalette.danger, fraction: (clamped - 20.0) / 10.0)
        }
    }

    private static func interpolateColor(from: SKColor, to: SKColor, fraction: CGFloat) -> SKColor {
        let clamped = min(max(fraction, 0), 1)
        var fromRed: CGFloat = 0
        var fromGreen: CGFloat = 0
        var fromBlue: CGFloat = 0
        var fromAlpha: CGFloat = 0
        var toRed: CGFloat = 0
        var toGreen: CGFloat = 0
        var toBlue: CGFloat = 0
        var toAlpha: CGFloat = 0

        from.getRed(&fromRed, green: &fromGreen, blue: &fromBlue, alpha: &fromAlpha)
        to.getRed(&toRed, green: &toGreen, blue: &toBlue, alpha: &toAlpha)

        return SKColor(
            red: fromRed + (toRed - fromRed) * clamped,
            green: fromGreen + (toGreen - fromGreen) * clamped,
            blue: fromBlue + (toBlue - fromBlue) * clamped,
            alpha: fromAlpha + (toAlpha - fromAlpha) * clamped
        )
    }

    private static func arrowPath() -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -22, y: -5))
        path.addLine(to: CGPoint(x: 2, y: -5))
        path.addLine(to: CGPoint(x: 2, y: -12))
        path.addLine(to: CGPoint(x: 22, y: 0))
        path.addLine(to: CGPoint(x: 2, y: 12))
        path.addLine(to: CGPoint(x: 2, y: 5))
        path.addLine(to: CGPoint(x: -22, y: 5))
        path.closeSubpath()
        return path
    }
}
