import SpriteKit

final class HighScoreScene: SKScene {
    private let backButton = SKShapeNode(rectOf: CGSize(width: 132, height: 40), cornerRadius: 10)

    override func didMove(to view: SKView) {
        rebuild()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard oldSize != size else { return }
        rebuild()
    }

    private func rebuild() {
        backgroundColor = GamePalette.deepOcean
        removeAllChildren()
        backButton.removeAllChildren()

        let panelSize = CGSize(width: min(size.width - 30, 360), height: min(size.height * 0.62, 500))
        let rowSpacing = min(32, max(24, (panelSize.height - 72) / CGFloat(LevelCatalog.allLevels.count)))

        let backdrop = SKSpriteNode(color: GamePalette.deepOcean, size: size)
        backdrop.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        backdrop.zPosition = -100
        addChild(backdrop)

        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = "HIGH SCORES"
        title.fontSize = 30
        title.fontColor = GamePalette.uiLight
        title.position = CGPoint(x: size.width * 0.5, y: size.height * 0.91)
        addChild(title)

        let subtitle = SKLabelNode(fontNamed: "Menlo-Bold")
        subtitle.text = "Fastest time for each regatta level"
        subtitle.fontSize = 16
        subtitle.fontColor = GamePalette.warning
        subtitle.position = CGPoint(x: size.width * 0.5, y: size.height * 0.86)
        addChild(subtitle)

        let panel = SKShapeNode(rectOf: panelSize, cornerRadius: 14)
        panel.fillColor = GamePalette.uiDark.withAlphaComponent(0.84)
        panel.strokeColor = GamePalette.uiLight
        panel.lineWidth = 4
        panel.position = CGPoint(x: size.width * 0.5, y: size.height * 0.50)
        addChild(panel)

        for (index, level) in LevelCatalog.allLevels.enumerated() {
            let y = panelSize.height * 0.5 - 34 - CGFloat(index) * rowSpacing

            let levelLabel = SKLabelNode(fontNamed: "Menlo-Bold")
            levelLabel.text = "L\(level.number)"
            levelLabel.fontSize = 16
            levelLabel.fontColor = GamePalette.sunOrange
            levelLabel.horizontalAlignmentMode = .left
            levelLabel.position = CGPoint(x: -panelSize.width * 0.5 + 18, y: y)
            panel.addChild(levelLabel)

            let nameLabel = SKLabelNode(fontNamed: "Menlo-Bold")
            nameLabel.text = "Level \(level.number)"
            nameLabel.fontSize = 15
            nameLabel.fontColor = GamePalette.uiLight
            nameLabel.horizontalAlignmentMode = .left
            nameLabel.position = CGPoint(x: -panelSize.width * 0.5 + 58, y: y)
            panel.addChild(nameLabel)

            let scoreLabel = SKLabelNode(fontNamed: "Menlo-Bold")
            scoreLabel.text = HighScoreStore.bestFormattedScore(for: level)
            scoreLabel.fontSize = 16
            scoreLabel.fontColor = GamePalette.success
            scoreLabel.horizontalAlignmentMode = .right
            scoreLabel.position = CGPoint(x: panelSize.width * 0.5 - 18, y: y)
            panel.addChild(scoreLabel)
        }

        backButton.fillColor = GamePalette.surfPink.withAlphaComponent(0.94)
        backButton.strokeColor = GamePalette.uiLight
        backButton.lineWidth = 3
        backButton.position = CGPoint(x: size.width * 0.5, y: size.height * 0.08)
        backButton.name = "back_button"
        addChild(backButton)

        let backLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        backLabel.text = "BACK"
        backLabel.fontSize = 18
        backLabel.fontColor = GamePalette.uiLight
        backLabel.verticalAlignmentMode = .center
        backLabel.position = CGPoint(x: 0, y: -5)
        backLabel.zPosition = 1
        backButton.addChild(backLabel)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let tappedNodes = nodes(at: location)
        guard tappedNodes.contains(where: { $0.name == "back_button" || $0.parent?.name == "back_button" }) else { return }

        let scene = MenuScene(size: size)
        scene.scaleMode = .resizeFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }
}
