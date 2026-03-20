import SpriteKit

final class SettingsScene: SKScene {
    private let backButton = SKShapeNode(rectOf: CGSize(width: 132, height: 40), cornerRadius: 10)

    override func didMove(to view: SKView) {
        rebuild()
    }

    private func rebuild() {
        backgroundColor = GamePalette.deepOcean
        removeAllChildren()

        let settings = GameSettingsStore.load()

        let backdrop = SKSpriteNode(color: GamePalette.deepOcean, size: size)
        backdrop.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        backdrop.zPosition = -100
        addChild(backdrop)

        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = "SETTINGS"
        title.fontSize = 30
        title.fontColor = GamePalette.uiLight
        title.position = CGPoint(x: size.width * 0.5, y: size.height * 0.91)
        addChild(title)

        addSectionTitle("CONTROL ORIENTATION", at: CGPoint(x: size.width * 0.5, y: size.height * 0.78))
        let orientationButtons: [(String, String, Bool)] = ControlOrientationMode.allCases.map {
            ("orientation_\($0.rawValue)", $0.title, settings.orientationMode == $0)
        }
        addOptionRow(buttons: orientationButtons, center: CGPoint(x: size.width * 0.5, y: size.height * 0.70), selectedFill: GamePalette.surfPink)

        let orientationNote = SKLabelNode(fontNamed: "Menlo-Bold")
        orientationNote.text = "AUTO flips after the buoy. ADJUSTABLE shows a flip button."
        orientationNote.fontSize = 14
        orientationNote.fontColor = GamePalette.warning
        orientationNote.position = CGPoint(x: size.width * 0.5, y: size.height * 0.63)
        addChild(orientationNote)

        addSectionTitle("INPUT STYLE", at: CGPoint(x: size.width * 0.5, y: size.height * 0.49))
        let inputButtons: [(String, String, Bool)] = ControlInputMode.allCases.map {
            ("input_\($0.rawValue)", $0.title, settings.inputMode == $0)
        }
        addOptionRow(buttons: inputButtons, center: CGPoint(x: size.width * 0.5, y: size.height * 0.41), selectedFill: GamePalette.success)

        let inputNote = SKLabelNode(fontNamed: "Menlo-Bold")
        inputNote.text = "GESTURES are default. BUTTONS restores on-screen stroke controls."
        inputNote.fontSize = 14
        inputNote.fontColor = GamePalette.warning
        inputNote.position = CGPoint(x: size.width * 0.5, y: size.height * 0.34)
        addChild(inputNote)

        backButton.removeAllChildren()
        backButton.fillColor = GamePalette.sunOrange.withAlphaComponent(0.94)
        backButton.strokeColor = GamePalette.uiLight
        backButton.lineWidth = 3
        backButton.position = CGPoint(x: size.width * 0.5, y: size.height * 0.10)
        backButton.name = "back_button"
        addChild(backButton)

        let backLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        backLabel.text = "BACK"
        backLabel.fontSize = 18
        backLabel.fontColor = GamePalette.uiDark
        backLabel.verticalAlignmentMode = .center
        backLabel.position = CGPoint(x: 0, y: -5)
        backLabel.zPosition = 1
        backButton.addChild(backLabel)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let tappedNodes = nodes(at: location)
        let tappedNames = Set(tappedNodes.compactMap { $0.name ?? $0.parent?.name })

        if tappedNames.contains("back_button") {
            let scene = MenuScene(size: size)
            scene.scaleMode = .aspectFill
            view?.presentScene(scene, transition: .fade(withDuration: 0.35))
            return
        }

        for orientationMode in ControlOrientationMode.allCases {
            if tappedNames.contains("orientation_\(orientationMode.rawValue)") {
                GameSettingsStore.updateOrientationMode(orientationMode)
                rebuild()
                return
            }
        }

        for inputMode in ControlInputMode.allCases {
            if tappedNames.contains("input_\(inputMode.rawValue)") {
                GameSettingsStore.updateInputMode(inputMode)
                rebuild()
                return
            }
        }
    }

    private func addSectionTitle(_ text: String, at position: CGPoint) {
        let label = SKLabelNode(fontNamed: "Menlo-Bold")
        label.text = text
        label.fontSize = 20
        label.fontColor = GamePalette.uiLight
        label.position = position
        addChild(label)
    }

    private func addOptionRow(buttons: [(name: String, title: String, selected: Bool)], center: CGPoint, selectedFill: SKColor) {
        let spacing: CGFloat = 122
        let startX = center.x - spacing * CGFloat(buttons.count - 1) * 0.5

        for (index, button) in buttons.enumerated() {
            let node = SKShapeNode(rectOf: CGSize(width: 112, height: 42), cornerRadius: 10)
            node.fillColor = (button.selected ? selectedFill : GamePalette.uiDark).withAlphaComponent(0.92)
            node.strokeColor = GamePalette.uiLight
            node.lineWidth = 3
            node.position = CGPoint(x: startX + CGFloat(index) * spacing, y: center.y)
            node.name = button.name
            addChild(node)

            let label = SKLabelNode(fontNamed: "Menlo-Bold")
            label.text = button.title
            label.fontSize = 16
            label.fontColor = button.selected ? GamePalette.uiDark : GamePalette.uiLight
            label.verticalAlignmentMode = .center
            label.position = CGPoint(x: 0, y: -5)
            label.zPosition = 1
            node.addChild(label)
        }
    }
}
