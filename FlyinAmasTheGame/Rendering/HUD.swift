import SpriteKit

final class HUD: SKNode {
    private let speedBar = SKSpriteNode(color: GamePalette.success, size: CGSize(width: 4, height: 14))
    private let speedFrame = SKShapeNode(rectOf: CGSize(width: 132, height: 24), cornerRadius: 4)
    private let timerFrame = SKShapeNode(rectOf: CGSize(width: 136, height: 44), cornerRadius: 8)
    private let headingLabel = SKLabelNode(fontNamed: "Menlo-Bold")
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
        speedFrame.position = CGPoint(x: -116, y: 0)
        addChild(speedFrame)

        speedBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        speedBar.position = CGPoint(x: -178, y: 0)
        addChild(speedBar)

        timerFrame.strokeColor = GamePalette.uiLight
        timerFrame.fillColor = GamePalette.uiDark.withAlphaComponent(0.82)
        timerFrame.lineWidth = 3
        timerFrame.position = CGPoint(x: 124, y: -2)
        addChild(timerFrame)

        headingLabel.fontSize = 14
        headingLabel.fontColor = GamePalette.warning
        headingLabel.position = CGPoint(x: -116, y: 8)
        addChild(headingLabel)

        timerTitleLabel.fontSize = 11
        timerTitleLabel.fontColor = GamePalette.warning
        timerTitleLabel.position = CGPoint(x: 124, y: 8)
        timerTitleLabel.text = "RACE TIME"
        addChild(timerTitleLabel)

        timerLabel.fontSize = 18
        timerLabel.fontColor = GamePalette.uiLight
        timerLabel.position = CGPoint(x: 124, y: -7)
        addChild(timerLabel)

        penaltyLabel.fontSize = 11
        penaltyLabel.fontColor = GamePalette.warning
        penaltyLabel.position = CGPoint(x: 124, y: -23)
        addChild(penaltyLabel)

        statusLabel.fontSize = 16
        statusLabel.fontColor = GamePalette.surfPink
        statusLabel.position = CGPoint(x: 0, y: -58)
        addChild(statusLabel)
    }

    func layout(in size: CGSize) {
        position = CGPoint(x: 0, y: size.height * 0.5 - 104)
    }

    func update(speed: CGFloat, heading: CGFloat, elapsed: TimeInterval, penalties: TimeInterval, lastStroke: StrokeInput?, status: String?) {
        speedBar.size.width = max(4, min(116, speed / GameConstants.maximumSpeed * 116))

        let headingDegrees = Int((heading * 180 / .pi).truncatingRemainder(dividingBy: 360).rounded())
        headingLabel.text = "HDG \(headingDegrees)°"
        timerLabel.text = Self.formatTime(elapsed)
        penaltyLabel.text = penalties > 0 ? "Penalty +\(String(format: "%.1f", penalties))s" : "Penalty +0.0s"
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
