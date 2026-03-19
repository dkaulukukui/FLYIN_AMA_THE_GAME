import SpriteKit

final class TutorialScene: SKScene {
    private let backButton = SKShapeNode(rectOf: CGSize(width: 132, height: 40), cornerRadius: 10)

    override func didMove(to view: SKView) {
        backgroundColor = GamePalette.deepOcean
        removeAllChildren()

        let backdrop = SKSpriteNode(color: GamePalette.deepOcean, size: size)
        backdrop.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        backdrop.zPosition = -100
        addChild(backdrop)

        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = "TUTORIAL"
        title.fontSize = 30
        title.fontColor = GamePalette.uiLight
        title.position = CGPoint(x: size.width * 0.5, y: size.height * 0.90)
        addChild(title)

        addPanel(
            title: "GESTURES",
            lines: [
                "Tap left half, lower screen: Left Paddle",
                "Tap right half, lower screen: Right Paddle",
                "Swipe right on left: Left J-Stroke",
                "Swipe left on right: Right J-Stroke",
                "Hold left or right: Poke",
                "Swipe up below canoe: PUSH boost",
                "Tap top-middle area: Pause",
                "After the buoy, left/right controls swap"
            ],
            center: CGPoint(x: size.width * 0.5, y: size.height * 0.66),
            panelSize: CGSize(width: min(size.width - 36, 360), height: 244)
        )

        addPanel(
            title: "INDICATORS",
            lines: [
                "Speed bar: canoe speed",
                "Stamina bar: controls cruise and recovery",
                "Current arrow: water direction and strength",
                "Wind arrow: wind direction and strength",
                "PADDLE, J, POKE, PUSH flashes: gesture accepted",
                "Status text: lane, buoy, and turn messages"
            ],
            center: CGPoint(x: size.width * 0.5, y: size.height * 0.36),
            panelSize: CGSize(width: min(size.width - 36, 360), height: 198)
        )

        backButton.fillColor = GamePalette.surfPink.withAlphaComponent(0.94)
        backButton.strokeColor = GamePalette.uiLight
        backButton.lineWidth = 3
        backButton.position = CGPoint(x: size.width * 0.5, y: size.height * 0.10)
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
        scene.scaleMode = .aspectFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }

    private func addPanel(title: String, lines: [String], center: CGPoint, panelSize: CGSize) {
        let panel = SKShapeNode(rectOf: panelSize, cornerRadius: 12)
        panel.fillColor = GamePalette.uiDark.withAlphaComponent(0.84)
        panel.strokeColor = GamePalette.uiLight
        panel.lineWidth = 4
        panel.position = center
        addChild(panel)

        let header = SKLabelNode(fontNamed: "Menlo-Bold")
        header.text = title
        header.fontSize = 19
        header.fontColor = GamePalette.warning
        header.position = CGPoint(x: 0, y: panelSize.height * 0.5 - 34)
        panel.addChild(header)

        for (index, line) in lines.enumerated() {
            let label = SKLabelNode(fontNamed: "Menlo-Bold")
            label.text = line
            label.fontSize = 15
            label.fontColor = GamePalette.uiLight
            label.horizontalAlignmentMode = .center
            label.position = CGPoint(x: 0, y: panelSize.height * 0.5 - 64 - CGFloat(index) * 24)
            panel.addChild(label)
        }
    }
}
