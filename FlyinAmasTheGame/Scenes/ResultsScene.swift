import SpriteKit

final class ResultsScene: SKScene {
    private let rawTime: TimeInterval
    private let penaltyTime: TimeInterval
    private var finishTime: TimeInterval { rawTime + penaltyTime }

    init(size: CGSize, rawTime: TimeInterval, penaltyTime: TimeInterval) {
        self.rawTime = rawTime
        self.penaltyTime = penaltyTime
        super.init(size: size)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func didMove(to view: SKView) {
        backgroundColor = GamePalette.oceanA

        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = "RACE COMPLETE"
        title.fontSize = 28
        title.fontColor = GamePalette.uiLight
        title.position = CGPoint(x: size.width * 0.5, y: size.height * 0.72)
        addChild(title)

        let timeLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        timeLabel.text = formattedTime(finishTime)
        timeLabel.fontSize = 24
        timeLabel.fontColor = GamePalette.sunOrange
        timeLabel.position = CGPoint(x: size.width * 0.5, y: size.height * 0.58)
        addChild(timeLabel)

        let splitLabel = SKLabelNode(fontNamed: "Menlo")
        splitLabel.text = "Base \(formattedTime(rawTime))   Pen +\(String(format: "%.1f", penaltyTime))s"
        splitLabel.fontSize = 15
        splitLabel.fontColor = GamePalette.uiLight
        splitLabel.position = CGPoint(x: size.width * 0.5, y: size.height * 0.52)
        addChild(splitLabel)

        let stars = SKLabelNode(fontNamed: "Menlo-Bold")
        stars.text = String(repeating: "★", count: starCount(for: finishTime))
        stars.fontSize = 32
        stars.fontColor = GamePalette.success
        stars.position = CGPoint(x: size.width * 0.5, y: size.height * 0.44)
        addChild(stars)

        let hint = SKLabelNode(fontNamed: "Menlo")
        hint.text = "Tap to Retry"
        hint.fontSize = 18
        hint.fontColor = GamePalette.surfPink
        hint.position = CGPoint(x: size.width * 0.5, y: size.height * 0.28)
        addChild(hint)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        let scene = MenuScene(size: size)
        scene.scaleMode = .aspectFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }

    private func starCount(for time: TimeInterval) -> Int {
        if time < GameConstants.threeStarTime { return 3 }
        if time < GameConstants.twoStarTime { return 2 }
        return 1
    }

    private func formattedTime(_ value: TimeInterval) -> String {
        let total = Int(value)
        let minutes = total / 60
        let seconds = total % 60
        let hundredths = Int((value - floor(value)) * 100)
        return String(format: "%02d:%02d.%02d", minutes, seconds, hundredths)
    }
}
