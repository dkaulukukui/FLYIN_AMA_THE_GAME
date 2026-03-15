import SpriteKit

final class HUD: SKNode {
    private let speedBar = SKSpriteNode(color: GamePalette.success, size: CGSize(width: 4, height: 14))
    private let speedFrame = SKShapeNode(rectOf: CGSize(width: 124, height: 18), cornerRadius: 2)
    private let headingLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let timerLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let strokeLabel = SKLabelNode(fontNamed: "Menlo-Bold")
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
        speedFrame.fillColor = GamePalette.uiDark
        speedFrame.position = CGPoint(x: -120, y: 0)
        addChild(speedFrame)

        speedBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        speedBar.position = CGPoint(x: -180, y: 0)
        addChild(speedBar)

        headingLabel.fontSize = 14
        headingLabel.fontColor = GamePalette.uiLight
        headingLabel.position = CGPoint(x: 0, y: 8)
        addChild(headingLabel)

        timerLabel.fontSize = 14
        timerLabel.fontColor = GamePalette.uiLight
        timerLabel.position = CGPoint(x: 0, y: -12)
        addChild(timerLabel)

        strokeLabel.fontSize = 14
        strokeLabel.fontColor = GamePalette.uiLight
        strokeLabel.horizontalAlignmentMode = .right
        strokeLabel.position = CGPoint(x: 180, y: -4)
        addChild(strokeLabel)

        statusLabel.fontSize = 16
        statusLabel.fontColor = GamePalette.warning
        statusLabel.position = CGPoint(x: 0, y: -240)
        addChild(statusLabel)
    }

    func layout(in size: CGSize) {
        position = CGPoint(x: size.width * 0.5, y: size.height - 48)
    }

    func update(speed: CGFloat, heading: CGFloat, elapsed: TimeInterval, lastStroke: StrokeInput?, status: String?) {
        speedBar.size.width = max(4, min(116, speed / GameConstants.maximumSpeed * 116))

        let headingDegrees = Int((heading * 180 / .pi).truncatingRemainder(dividingBy: 360).rounded())
        headingLabel.text = "HDG \(headingDegrees)°"
        timerLabel.text = Self.formatTime(elapsed)

        if let stroke = lastStroke {
            strokeLabel.text = "\(stroke.type.rawValue) \(stroke.side.rawValue)"
        } else {
            strokeLabel.text = "—"
        }
        statusLabel.text = status
    }

    private static func formatTime(_ value: TimeInterval) -> String {
        let total = Int(value)
        let minutes = total / 60
        let seconds = total % 60
        let hundredths = Int((value - floor(value)) * 100)
        return String(format: "%02d:%02d.%02d", minutes, seconds, hundredths)
    }
}
