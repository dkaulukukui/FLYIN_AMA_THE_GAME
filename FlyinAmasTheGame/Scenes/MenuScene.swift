import SpriteKit

final class MenuScene: SKScene {
    private let startButton = SKShapeNode(rectOf: CGSize(width: 170, height: 42), cornerRadius: 10)
    private let tutorialButton = SKShapeNode(rectOf: CGSize(width: 170, height: 42), cornerRadius: 10)
    private let highScoresButton = SKShapeNode(rectOf: CGSize(width: 170, height: 42), cornerRadius: 10)
    private let settingsButton = SKShapeNode(rectOf: CGSize(width: 170, height: 42), cornerRadius: 10)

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

        let backdrop = SKSpriteNode(color: GamePalette.oceanA, size: size)
        backdrop.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        backdrop.zPosition = -100
        addChild(backdrop)

        let sun = SKSpriteNode(texture: PixelArtGenerator.filledTexture(size: CGSize(width: 56, height: 56), color: GamePalette.sunOrange))
        sun.position = CGPoint(x: size.width * 0.5, y: size.height * 0.78)
        sun.alpha = 0.95
        addChild(sun)

        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = "Flyin Amas, The Game"
        title.fontSize = 28
        title.fontColor = GamePalette.uiLight
        title.position = CGPoint(x: size.width * 0.5, y: size.height * 0.65)
        addChild(title)

        let subtitle = SKLabelNode(fontNamed: "Menlo-Bold")
        subtitle.text = "Regatta Season"
        subtitle.fontSize = 22
        subtitle.fontColor = GamePalette.uiDark
        subtitle.position = CGPoint(x: size.width * 0.5, y: size.height * 0.58)
        addChild(subtitle)

        configureButton(startButton, title: "START REGATTA", fillColor: GamePalette.surfPink)
        startButton.position = CGPoint(x: size.width * 0.5, y: size.height * 0.43)
        startButton.name = "start_button"
        addChild(startButton)

        configureButton(tutorialButton, title: "TUTORIAL", fillColor: GamePalette.warning)
        tutorialButton.position = CGPoint(x: size.width * 0.5, y: size.height * 0.35)
        tutorialButton.name = "tutorial_button"
        addChild(tutorialButton)

        configureButton(highScoresButton, title: "HIGH SCORES", fillColor: GamePalette.sunOrange)
        highScoresButton.position = CGPoint(x: size.width * 0.5, y: size.height * 0.27)
        highScoresButton.name = "high_scores_button"
        addChild(highScoresButton)

        configureButton(settingsButton, title: "SETTINGS", fillColor: GamePalette.success)
        settingsButton.position = CGPoint(x: size.width * 0.5, y: size.height * 0.19)
        settingsButton.name = "settings_button"
        addChild(settingsButton)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let tappedNodes = nodes(at: location)

        let scene: SKScene
        if tappedNodes.contains(where: { $0.name == "tutorial_button" || $0.parent?.name == "tutorial_button" }) {
            scene = TutorialScene(size: size)
        } else if tappedNodes.contains(where: { $0.name == "high_scores_button" || $0.parent?.name == "high_scores_button" }) {
            scene = HighScoreScene(size: size)
        } else if tappedNodes.contains(where: { $0.name == "settings_button" || $0.parent?.name == "settings_button" }) {
            scene = SettingsScene(size: size)
        } else if tappedNodes.contains(where: { $0.name == "start_button" || $0.parent?.name == "start_button" }) {
            scene = GameScene(size: size, level: LevelCatalog.firstLevel)
        } else {
            return
        }

        scene.scaleMode = .resizeFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }

    private func configureButton(_ button: SKShapeNode, title: String, fillColor: SKColor) {
        button.removeAllChildren()
        button.fillColor = fillColor.withAlphaComponent(0.92)
        button.strokeColor = GamePalette.uiLight
        button.lineWidth = 3

        let label = SKLabelNode(fontNamed: "Menlo-Bold")
        label.text = title
        label.fontSize = 18
        label.fontColor = title == "TUTORIAL" || title == "HIGH SCORES" || title == "SETTINGS" ? GamePalette.uiDark : GamePalette.uiLight
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: -5)
        label.zPosition = 1
        button.addChild(label)
    }
}
