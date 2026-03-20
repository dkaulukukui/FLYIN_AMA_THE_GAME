import SpriteKit

final class HUD: SKNode {
    private struct LayoutGrid {
        struct Row {
            let widths: [CGFloat]
            let gap: CGFloat
            let centerY: CGFloat

            var totalWidth: CGFloat {
                widths.reduce(0, +) + gap * CGFloat(max(0, widths.count - 1))
            }

            func center(at index: Int) -> CGPoint {
                let startX = -totalWidth * 0.5
                let leadingWidth = widths.prefix(index).reduce(0, +)
                let leadingGap = gap * CGFloat(index)
                return CGPoint(
                    x: startX + leadingWidth + leadingGap + widths[index] * 0.5,
                    y: centerY
                )
            }
        }

        let topRow: Row
        let bottomRow: Row
        let topSideSize: CGSize
        let timerSize: CGSize
        let bottomPanelSize: CGSize
        let staminaTrackSize: CGSize
        let timerCenterY: CGFloat
        let levelY: CGFloat
        let statusY: CGFloat
    }

    private let speedBar = SKSpriteNode(color: GamePalette.success, size: CGSize(width: 4, height: 14))
    private let speedFrame = SKShapeNode(rectOf: CGSize(width: 144, height: 44), cornerRadius: 8)
    private let currentFrame = SKShapeNode(rectOf: CGSize(width: 90, height: 42), cornerRadius: 8)
    private let windFrame = SKShapeNode(rectOf: CGSize(width: 90, height: 42), cornerRadius: 8)
    private let staminaFrame = SKShapeNode(rectOf: CGSize(width: 144, height: 42), cornerRadius: 8)
    private let timerFrame = SKShapeNode(rectOf: CGSize(width: 152, height: 62), cornerRadius: 8)
    private let speedTitleLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let currentTitleLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let windTitleLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let staminaTitleLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let currentArrow = SKShapeNode()
    private let windArrow = SKShapeNode()
    private let staminaBarBackground = SKShapeNode(rectOf: CGSize(width: 96, height: 12), cornerRadius: 5)
    private let staminaBar = SKSpriteNode(color: GamePalette.success, size: CGSize(width: 4, height: 10))
    private let timerTitleLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let timerLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let penaltyLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let levelLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let statusLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private var speedBarMaxWidth: CGFloat = 116
    private var staminaBarMaxWidth: CGFloat = 96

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
        speedFrame.position = CGPoint(x: -116, y: 18)
        addChild(speedFrame)

        speedBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        speedBar.position = CGPoint(x: -180, y: 8)
        addChild(speedBar)

        speedTitleLabel.fontSize = 13
        speedTitleLabel.fontColor = GamePalette.warning
        speedTitleLabel.horizontalAlignmentMode = .center
        speedTitleLabel.position = CGPoint(x: -116, y: 24)
        speedTitleLabel.text = "SPEED"
        addChild(speedTitleLabel)

        setupEnvironmentFrame(currentFrame, position: CGPoint(x: -116, y: -32))
        setupEnvironmentFrame(windFrame, position: CGPoint(x: -116, y: -80))
        setupEnvironmentFrame(staminaFrame, position: CGPoint(x: -116, y: -128))

        setupEnvironmentLabel(currentTitleLabel, text: "CURRENT", position: CGPoint(x: -180, y: -22))
        setupEnvironmentLabel(windTitleLabel, text: "WIND", position: CGPoint(x: -180, y: -70))
        setupEnvironmentLabel(staminaTitleLabel, text: "STAMINA", position: CGPoint(x: -180, y: -118))

        setupArrow(currentArrow, position: CGPoint(x: -116, y: -32))
        setupArrow(windArrow, position: CGPoint(x: -116, y: -80))
        setupStaminaBar()

        timerFrame.strokeColor = GamePalette.uiLight
        timerFrame.fillColor = GamePalette.uiDark.withAlphaComponent(0.82)
        timerFrame.lineWidth = 3
        timerFrame.position = CGPoint(x: 124, y: 9)
        addChild(timerFrame)

        timerTitleLabel.fontSize = 13
        timerTitleLabel.fontColor = GamePalette.warning
        timerTitleLabel.position = CGPoint(x: 124, y: 20)
        timerTitleLabel.text = "RACE TIME"
        addChild(timerTitleLabel)

        timerLabel.fontSize = 21
        timerLabel.fontColor = GamePalette.uiLight
        timerLabel.position = CGPoint(x: 124, y: 3)
        addChild(timerLabel)

        penaltyLabel.fontSize = 12
        penaltyLabel.fontColor = GamePalette.warning
        penaltyLabel.position = CGPoint(x: 124, y: -13)
        addChild(penaltyLabel)

        levelLabel.fontSize = 16
        levelLabel.fontColor = GamePalette.sunOrange
        levelLabel.position = CGPoint(x: 0, y: -30)
        addChild(levelLabel)

        statusLabel.fontSize = 19
        statusLabel.fontColor = GamePalette.surfPink
        statusLabel.position = CGPoint(x: 0, y: -168)
        addChild(statusLabel)
    }

    func layout(in size: CGSize) {
        position = .zero
        let grid = makeLayoutGrid(for: size)
        let currentCenter = grid.topRow.center(at: 0)
        let timerCenter = CGPoint(x: grid.topRow.center(at: 1).x, y: grid.timerCenterY)
        let windCenter = grid.topRow.center(at: 2)
        let speedCenter = grid.bottomRow.center(at: 0)
        let staminaCenter = grid.bottomRow.center(at: 1)

        applyRoundedRect(currentFrame, size: grid.topSideSize)
        applyRoundedRect(windFrame, size: grid.topSideSize)
        applyRoundedRect(timerFrame, size: grid.timerSize)
        applyRoundedRect(speedFrame, size: grid.bottomPanelSize)
        applyRoundedRect(staminaFrame, size: grid.bottomPanelSize)
        applyRoundedRect(staminaBarBackground, size: grid.staminaTrackSize, lineWidth: 2)

        speedBarMaxWidth = grid.bottomPanelSize.width - 24
        staminaBarMaxWidth = grid.staminaTrackSize.width - 2

        currentFrame.position = currentCenter
        currentTitleLabel.position = CGPoint(x: currentCenter.x, y: currentCenter.y + 11)
        currentArrow.position = CGPoint(x: currentCenter.x, y: currentCenter.y - 6)

        windFrame.position = windCenter
        windTitleLabel.position = CGPoint(x: windCenter.x, y: windCenter.y + 11)
        windArrow.position = CGPoint(x: windCenter.x, y: windCenter.y - 6)

        timerFrame.position = timerCenter
        timerTitleLabel.position = CGPoint(x: timerCenter.x, y: timerCenter.y + 14)
        timerLabel.position = CGPoint(x: timerCenter.x, y: timerCenter.y - 6)
        penaltyLabel.position = CGPoint(x: timerCenter.x, y: timerCenter.y - 22)
        levelLabel.position = CGPoint(x: timerCenter.x, y: grid.levelY)

        speedFrame.position = speedCenter
        speedTitleLabel.position = CGPoint(x: speedCenter.x, y: speedCenter.y + 8)
        speedBar.position = CGPoint(x: speedCenter.x - speedBarMaxWidth * 0.5, y: speedCenter.y - 9)

        staminaFrame.position = staminaCenter
        staminaTitleLabel.position = CGPoint(x: staminaCenter.x, y: staminaCenter.y + 8)
        staminaBarBackground.position = CGPoint(x: staminaCenter.x, y: staminaCenter.y - 9)
        staminaBar.position = CGPoint(x: staminaCenter.x - staminaBarMaxWidth * 0.5, y: staminaCenter.y - 9)

        statusLabel.position = CGPoint(x: 0, y: grid.statusY)
    }

    func update(
        speed: CGFloat,
        heading: CGFloat,
        elapsed: TimeInterval,
        penalties: TimeInterval,
        lastStroke: StrokeInput?,
        crewStamina: CGFloat,
        levelNumber: Int,
        current: CGVector,
        wind: CGVector,
        status: String?
    ) {
        speedBar.size.width = max(4, min(speedBarMaxWidth, speed / GameConstants.maximumSpeed * speedBarMaxWidth))

        timerLabel.text = Self.formatTime(elapsed)
        penaltyLabel.text = penalties > 0 ? "Penalty +\(String(format: "%.1f", penalties))s" : "Penalty +0.0s"
        levelLabel.text = "LEVEL \(levelNumber)"
        updateArrow(currentArrow, with: current)
        updateArrow(windArrow, with: wind)
        updateStaminaBar(crewStamina)
        statusLabel.text = status
    }

    private func setupEnvironmentFrame(_ frame: SKShapeNode, position: CGPoint) {
        frame.strokeColor = GamePalette.uiLight
        frame.fillColor = GamePalette.uiDark.withAlphaComponent(0.82)
        frame.lineWidth = 3
        frame.position = position
        addChild(frame)
    }

    private func setupEnvironmentLabel(_ label: SKLabelNode, text: String, position: CGPoint) {
        label.fontSize = 11
        label.fontColor = GamePalette.warning
        label.horizontalAlignmentMode = .center
        label.verticalAlignmentMode = .center
        label.position = position
        label.text = text
        addChild(label)
    }

    private func setupArrow(_ arrow: SKShapeNode, position: CGPoint) {
        arrow.path = Self.arrowPath()
        arrow.lineJoin = .round
        arrow.lineCap = .round
        arrow.lineWidth = 2.5
        arrow.position = position
        arrow.strokeColor = GamePalette.oceanB
        arrow.fillColor = GamePalette.oceanB
        addChild(arrow)
    }

    private func setupStaminaBar() {
        staminaBarBackground.fillColor = GamePalette.panelShadow
        staminaBarBackground.strokeColor = GamePalette.uiLight.withAlphaComponent(0.55)
        staminaBarBackground.lineWidth = 2
        staminaBarBackground.position = CGPoint(x: -116, y: -136)
        addChild(staminaBarBackground)

        staminaBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        staminaBar.position = CGPoint(x: -164, y: -136)
        addChild(staminaBar)
    }

    private func updateStaminaBar(_ stamina: CGFloat) {
        let clamped = min(max(stamina, 0), 1)
        staminaBar.size.width = max(4, staminaBarMaxWidth * clamped)
        staminaBar.color = Self.staminaColor(for: clamped)
    }

    private func makeLayoutGrid(for size: CGSize) -> LayoutGrid {
        let outerInset: CGFloat = 18
        let topGap: CGFloat = 12
        let topAvailableWidth = size.width - outerInset * 2
        let minimumSideWidth: CGFloat = 70
        let preferredTimerWidth = min(156, max(116, floor(topAvailableWidth * 0.40)))
        let maxTimerWidth = max(104, topAvailableWidth - minimumSideWidth * 2 - topGap * 2)
        let timerWidth = floor(min(preferredTimerWidth, maxTimerWidth))
        let topSideWidth = floor((topAvailableWidth - timerWidth - topGap * 2) * 0.5)
        let topSideSize = CGSize(width: topSideWidth, height: 42)
        let timerSize = CGSize(width: timerWidth, height: 62)

        let bottomGap: CGFloat = 24
        let bottomAvailableWidth = size.width - outerInset * 2
        let bottomPanelWidth = min(168, floor((bottomAvailableWidth - bottomGap) * 0.5))
        let bottomPanelSize = CGSize(width: bottomPanelWidth, height: 44)
        let staminaTrackSize = CGSize(width: bottomPanelWidth - 28, height: 12)
        let topRowHeight = max(topSideSize.height, timerSize.height)
        let topRowY = size.height * 0.5 - topRowHeight * 0.5 - 22
        let timerCenterY = topRowY - (timerSize.height - topSideSize.height) * 0.5 - 6
        let bottomRowY = -size.height * 0.5 + bottomPanelSize.height * 0.5 + 68

        return LayoutGrid(
            topRow: LayoutGrid.Row(widths: [topSideWidth, timerWidth, topSideWidth], gap: topGap, centerY: topRowY),
            bottomRow: LayoutGrid.Row(widths: [bottomPanelWidth, bottomPanelWidth], gap: bottomGap, centerY: bottomRowY),
            topSideSize: topSideSize,
            timerSize: timerSize,
            bottomPanelSize: bottomPanelSize,
            staminaTrackSize: staminaTrackSize,
            timerCenterY: timerCenterY,
            levelY: timerCenterY - timerSize.height * 0.5 - 16,
            statusY: bottomRowY + bottomPanelSize.height * 0.5 + 38
        )
    }

    private func applyRoundedRect(_ node: SKShapeNode, size: CGSize, lineWidth: CGFloat = 3) {
        node.path = CGPath(
            roundedRect: CGRect(
                x: -size.width * 0.5,
                y: -size.height * 0.5,
                width: size.width,
                height: size.height
            ),
            cornerWidth: 8,
            cornerHeight: 8,
            transform: nil
        )
        node.lineWidth = lineWidth
    }

    private func updateArrow(_ arrow: SKShapeNode, with vector: CGVector) {
        let magnitude = hypot(vector.dx, vector.dy)
        let knots = magnitude / GameConstants.environmentUnitsPerKnot
        let displayAngle = magnitude > 0.0001 ? atan2(vector.dy, vector.dx) : .pi / 2
        let scale = Self.arrowScale(forKnots: knots)
        let color = Self.arrowColor(forKnots: knots)

        arrow.zRotation = displayAngle
        arrow.setScale(scale)
        arrow.strokeColor = color
        arrow.fillColor = color
        arrow.alpha = 0.55 + min(0.45, knots / 30.0 * 0.45)
    }

    private static func formatTime(_ value: TimeInterval) -> String {
        let total = Int(value)
        let minutes = total / 60
        let seconds = total % 60
        let hundredths = Int((value - floor(value)) * 100)
        return String(format: "%02d:%02d.%02d", minutes, seconds, hundredths)
    }

    private static func arrowScale(forKnots knots: CGFloat) -> CGFloat {
        let clamped = min(max(knots, 0), 30)
        return 0.30 + (clamped / 30.0) * 1.00
    }

    private static func arrowColor(forKnots knots: CGFloat) -> SKColor {
        let clamped = min(max(knots, 0), 30)
        switch clamped {
        case ..<10:
            return interpolateColor(from: GamePalette.oceanB, to: GamePalette.success, fraction: clamped / 10.0)
        case ..<20:
            return interpolateColor(from: GamePalette.success, to: GamePalette.warning, fraction: (clamped - 10.0) / 10.0)
        default:
            return interpolateColor(from: GamePalette.warning, to: GamePalette.danger, fraction: (clamped - 20.0) / 10.0)
        }
    }

    private static func interpolateColor(from: SKColor, to: SKColor, fraction: CGFloat) -> SKColor {
        let clamped = min(max(fraction, 0), 1)
        var fromRed: CGFloat = 0
        var fromGreen: CGFloat = 0
        var fromBlue: CGFloat = 0
        var fromAlpha: CGFloat = 0
        var toRed: CGFloat = 0
        var toGreen: CGFloat = 0
        var toBlue: CGFloat = 0
        var toAlpha: CGFloat = 0

        from.getRed(&fromRed, green: &fromGreen, blue: &fromBlue, alpha: &fromAlpha)
        to.getRed(&toRed, green: &toGreen, blue: &toBlue, alpha: &toAlpha)

        return SKColor(
            red: fromRed + (toRed - fromRed) * clamped,
            green: fromGreen + (toGreen - fromGreen) * clamped,
            blue: fromBlue + (toBlue - fromBlue) * clamped,
            alpha: fromAlpha + (toAlpha - fromAlpha) * clamped
        )
    }

    private static func staminaColor(for stamina: CGFloat) -> SKColor {
        switch stamina {
        case ..<0.35:
            return interpolateColor(from: GamePalette.danger, to: GamePalette.warning, fraction: stamina / 0.35)
        case ..<0.7:
            return interpolateColor(from: GamePalette.warning, to: GamePalette.success, fraction: (stamina - 0.35) / 0.35)
        default:
            return GamePalette.success
        }
    }

    private static func arrowPath() -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -22, y: -5))
        path.addLine(to: CGPoint(x: 2, y: -5))
        path.addLine(to: CGPoint(x: 2, y: -12))
        path.addLine(to: CGPoint(x: 22, y: 0))
        path.addLine(to: CGPoint(x: 2, y: 12))
        path.addLine(to: CGPoint(x: 2, y: 5))
        path.addLine(to: CGPoint(x: -22, y: 5))
        path.closeSubpath()
        return path
    }
}
