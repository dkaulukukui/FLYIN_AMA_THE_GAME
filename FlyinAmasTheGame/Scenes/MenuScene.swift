import SpriteKit

final class MenuScene: SKScene {
    override func didMove(to view: SKView) {
        backgroundColor = GamePalette.oceanA
        removeAllChildren()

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
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        let scene = GameScene(size: size, level: Level1.buoyTurn)
        scene.scaleMode = .aspectFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }
}
