import SpriteKit

final class ResultsScene: SKScene {
    private let level: LevelData
    private let nextLevel: LevelData?
    private let rawTime: TimeInterval
    private let penaltyTime: TimeInterval
    private var finishTime: TimeInterval { rawTime + penaltyTime }

    init(size: CGSize, level: LevelData, nextLevel: LevelData?, rawTime: TimeInterval, penaltyTime: TimeInterval) {
        self.level = level
        self.nextLevel = nextLevel
        self.rawTime = rawTime
        self.penaltyTime = penaltyTime
        super.init(size: size)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func didMove(to view: SKView) {
        rebuild()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard oldSize != size else { return }
        rebuild()
    }

    private func rebuild() {
        backgroundColor = GamePalette.oceanA
        removeAllChildren()

        backgroundColor = GamePalette.oceanA

        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = nextLevel == nil ? "REGATTA COMPLETE" : "RACE COMPLETE"
        title.fontSize = 32
        title.fontColor = GamePalette.uiLight
        title.position = CGPoint(x: size.width * 0.5, y: size.height * 0.80)
        addChild(title)

        let subtitle = SKLabelNode(fontNamed: "Menlo-Bold")
        subtitle.text = level.name
        subtitle.fontSize = 21
        subtitle.fontColor = GamePalette.warning
        subtitle.position = CGPoint(x: size.width * 0.5, y: size.height * 0.73)
        addChild(subtitle)

        let timeLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        timeLabel.text = HighScoreStore.formattedTime(finishTime)
        timeLabel.fontSize = 28
        timeLabel.fontColor = GamePalette.sunOrange
        timeLabel.position = CGPoint(x: size.width * 0.5, y: size.height * 0.64)
        addChild(timeLabel)

        let splitLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        splitLabel.text = "Base \(HighScoreStore.formattedTime(rawTime))   Pen +\(String(format: "%.1f", penaltyTime))s"
        splitLabel.fontSize = 17
        splitLabel.fontColor = GamePalette.uiLight
        splitLabel.position = CGPoint(x: size.width * 0.5, y: size.height * 0.58)
        addChild(splitLabel)

        let stars = SKLabelNode(fontNamed: "Menlo-Bold")
        stars.text = String(repeating: "★", count: starCount(for: finishTime))
        stars.fontSize = 32
        stars.fontColor = GamePalette.success
        stars.position = CGPoint(x: size.width * 0.5, y: size.height * 0.50)
        addChild(stars)

        let tableTitle = SKLabelNode(fontNamed: "Menlo-Bold")
        tableTitle.text = "HIGH SCORES"
        tableTitle.fontSize = 19
        tableTitle.fontColor = GamePalette.warning
        tableTitle.position = CGPoint(x: size.width * 0.5, y: size.height * 0.40)
        addChild(tableTitle)

        let scores = HighScoreStore.formattedScores(for: level)
        for (index, score) in scores.enumerated() {
            let label = SKLabelNode(fontNamed: "Menlo-Bold")
            label.text = score
            label.fontSize = 17
            label.fontColor = GamePalette.uiLight
            label.position = CGPoint(x: size.width * 0.5, y: size.height * (0.34 - CGFloat(index) * 0.045))
            addChild(label)
        }

        let hint = SKLabelNode(fontNamed: "Menlo-Bold")
        hint.text = nextLevel.map { "Tap for Level \($0.number)" } ?? "Tap for Menu"
        hint.fontSize = 21
        hint.fontColor = GamePalette.surfPink
        hint.position = CGPoint(x: size.width * 0.5, y: size.height * 0.08)
        addChild(hint)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        let scene: SKScene
        if let nextLevel {
            scene = GameScene(size: size, level: nextLevel)
        } else {
            scene = MenuScene(size: size)
        }
        scene.scaleMode = .resizeFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }

    private func starCount(for time: TimeInterval) -> Int {
        if time < GameConstants.threeStarTime { return 3 }
        if time < GameConstants.twoStarTime { return 2 }
        return 1
    }
}
