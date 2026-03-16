import SpriteKit

final class MenuScene: SKScene {
    override func didMove(to view: SKView) {
        backgroundColor = GamePalette.oceanA
        removeAllChildren()

        let backdrop = SKSpriteNode(color: GamePalette.oceanA, size: size)
        backdrop.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        backdrop.zPosition = -100
        addChild(backdrop)

        let sun = SKSpriteNode(texture: PixelArtGenerator.filledTexture(size: CGSize(width: 56, height: 56), color: GamePalette.sunOrange))
        sun.position = CGPoint(x: size.width * 0.5, y: size.height * 0.78)
        sun.alpha = 0.95
        addChild(sun)

        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = "OC6 OUTRIGGER"
        title.fontSize = 30
        title.fontColor = GamePalette.uiLight
        title.position = CGPoint(x: size.width * 0.5, y: size.height * 0.65)
        addChild(title)

        let subtitle = SKLabelNode(fontNamed: "Menlo")
        subtitle.text = "THE BUOY TURN"
        subtitle.fontSize = 20
        subtitle.fontColor = GamePalette.uiDark
        subtitle.position = CGPoint(x: size.width * 0.5, y: size.height * 0.58)
        addChild(subtitle)

        let hint = SKLabelNode(fontNamed: "Menlo")
        hint.text = "Tap to Race"
        hint.fontSize = 18
        hint.fontColor = GamePalette.surfPink
        hint.position = CGPoint(x: size.width * 0.5, y: size.height * 0.36)
        addChild(hint)

        let tableTitle = SKLabelNode(fontNamed: "Menlo-Bold")
        tableTitle.text = "HIGH SCORES"
        tableTitle.fontSize = 16
        tableTitle.fontColor = GamePalette.warning
        tableTitle.position = CGPoint(x: size.width * 0.5, y: size.height * 0.26)
        addChild(tableTitle)

        let scores = HighScoreStore.formattedScores(for: Level1.buoyTurn)
        for (index, score) in scores.enumerated() {
            let label = SKLabelNode(fontNamed: "Menlo")
            label.text = score
            label.fontSize = 15
            label.fontColor = GamePalette.uiLight
            label.position = CGPoint(x: size.width * 0.5, y: size.height * (0.20 - CGFloat(index) * 0.045))
            addChild(label)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        let scene = GameScene(size: size, level: Level1.buoyTurn)
        scene.scaleMode = .aspectFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }
}
