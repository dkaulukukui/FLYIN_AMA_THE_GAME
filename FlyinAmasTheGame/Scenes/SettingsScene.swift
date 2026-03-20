import SpriteKit

final class SettingsScene: SKScene {
    private struct SettingsGrid {
        let sceneSize: CGSize
        let contentWidth: CGFloat
        let titleY: CGFloat
        let orientationTitleY: CGFloat
        let orientationRowY: CGFloat
        let orientationNoteY: CGFloat
        let inputTitleY: CGFloat
        let inputRowY: CGFloat
        let inputNoteY: CGFloat
        let backButtonY: CGFloat
        let buttonHeight: CGFloat = 42
        let buttonCornerRadius: CGFloat = 10
        let columnCount: Int = 6
        let gutter: CGFloat = 12

        var centerX: CGFloat {
            sceneSize.width * 0.5
        }

        var rowLeftX: CGFloat {
            centerX - contentWidth * 0.5
        }

        var columnWidth: CGFloat {
            floor((contentWidth - gutter * CGFloat(columnCount - 1)) / CGFloat(columnCount))
        }

        func frame(startColumn: Int, span: Int, centerY: CGFloat) -> CGRect {
            let width = columnWidth * CGFloat(span) + gutter * CGFloat(span - 1)
            let minX = rowLeftX + CGFloat(startColumn) * (columnWidth + gutter)
            return CGRect(
                x: minX,
                y: centerY - buttonHeight * 0.5,
                width: width,
                height: buttonHeight
            )
        }
    }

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

        let settings = GameSettingsStore.load()
        let grid = makeGrid()

        let backdrop = SKSpriteNode(color: GamePalette.deepOcean, size: size)
        backdrop.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        backdrop.zPosition = -100
        addChild(backdrop)

        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = "SETTINGS"
        title.fontSize = 30
        title.fontColor = GamePalette.uiLight
        title.position = CGPoint(x: grid.centerX, y: grid.titleY)
        addChild(title)

        addSectionTitle("CONTROL ORIENTATION", at: CGPoint(x: grid.centerX, y: grid.orientationTitleY))
        let orientationButtons: [(String, String, Bool)] = ControlOrientationMode.allCases.map {
            ("orientation_\($0.rawValue)", $0.title, settings.orientationMode == $0)
        }
        addOptionRow(
            buttons: orientationButtons,
            spans: [2, 2, 2],
            centerY: grid.orientationRowY,
            selectedFill: GamePalette.surfPink,
            grid: grid
        )

        let orientationNote = SKLabelNode(fontNamed: "Menlo-Bold")
        orientationNote.text = "AUTO flips after the buoy. ADJUSTABLE shows a flip button."
        orientationNote.fontSize = 14
        orientationNote.fontColor = GamePalette.warning
        orientationNote.position = CGPoint(x: grid.centerX, y: grid.orientationNoteY)
        addChild(orientationNote)

        addSectionTitle("INPUT STYLE", at: CGPoint(x: grid.centerX, y: grid.inputTitleY))
        let inputButtons: [(String, String, Bool)] = ControlInputMode.allCases.map {
            ("input_\($0.rawValue)", $0.title, settings.inputMode == $0)
        }
        addOptionRow(
            buttons: inputButtons,
            spans: [3, 3],
            centerY: grid.inputRowY,
            selectedFill: GamePalette.success,
            grid: grid
        )

        let inputNote = SKLabelNode(fontNamed: "Menlo-Bold")
        inputNote.text = "GESTURES are default. BUTTONS restores on-screen stroke controls."
        inputNote.fontSize = 14
        inputNote.fontColor = GamePalette.warning
        inputNote.position = CGPoint(x: grid.centerX, y: grid.inputNoteY)
        addChild(inputNote)

        backButton.removeAllChildren()
        backButton.fillColor = GamePalette.sunOrange.withAlphaComponent(0.94)
        backButton.strokeColor = GamePalette.uiLight
        backButton.lineWidth = 3
        backButton.position = CGPoint(x: grid.centerX, y: grid.backButtonY)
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
            scene.scaleMode = .resizeFill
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

    private func addOptionRow(
        buttons: [(name: String, title: String, selected: Bool)],
        spans: [Int],
        centerY: CGFloat,
        selectedFill: SKColor,
        grid: SettingsGrid
    ) {
        guard buttons.count == spans.count else { return }

        for (index, button) in buttons.enumerated() {
            let startColumn = spans.prefix(index).reduce(0, +)
            let frame = grid.frame(startColumn: startColumn, span: spans[index], centerY: centerY)
            let node = SKShapeNode(rectOf: frame.size, cornerRadius: grid.buttonCornerRadius)
            node.fillColor = (button.selected ? selectedFill : GamePalette.uiDark).withAlphaComponent(0.92)
            node.strokeColor = GamePalette.uiLight
            node.lineWidth = 3
            node.position = CGPoint(x: frame.midX, y: frame.midY)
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

    private func makeGrid() -> SettingsGrid {
        SettingsGrid(
            sceneSize: size,
            contentWidth: min(size.width - 40, 372),
            titleY: size.height * 0.90,
            orientationTitleY: size.height * 0.78,
            orientationRowY: size.height * 0.70,
            orientationNoteY: size.height * 0.63,
            inputTitleY: size.height * 0.49,
            inputRowY: size.height * 0.41,
            inputNoteY: size.height * 0.34,
            backButtonY: size.height * 0.10
        )
    }
}
