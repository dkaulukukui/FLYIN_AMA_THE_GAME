import SpriteKit
import UIKit

final class TutorialScene: SKScene {
    private struct LayoutMetrics {
        let titleY: CGFloat
        let scrollViewport: CGRect
        let panelWidth: CGFloat
        let panelGap: CGFloat
        let bodyFontSize: CGFloat
        let lineHeight: CGFloat
        let itemGap: CGFloat
        let panelPadding: CGFloat
        let headerHeight: CGFloat
        let backButtonY: CGFloat
    }

    private let backButton = SKShapeNode(rectOf: CGSize(width: 132, height: 40), cornerRadius: 10)
    private let scrollCropNode = SKCropNode()
    private let scrollMaskNode = SKSpriteNode(color: .white, size: .zero)
    private let contentNode = SKNode()
    private let scrollHintLabel = SKLabelNode(fontNamed: "Menlo-Bold")

    private var scrollViewport: CGRect = .zero
    private var scrollOffset: CGFloat = 0
    private var maximumScrollOffset: CGFloat = 0
    private var activeScrollTouch: UITouch?
    private var lastScrollLocation: CGPoint = .zero
    private var didScrollDuringTouch = false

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
        contentNode.removeAllChildren()
        scrollCropNode.removeAllChildren()
        activeScrollTouch = nil
        scrollOffset = 0
        maximumScrollOffset = 0

        let metrics = makeLayoutMetrics()
        scrollViewport = metrics.scrollViewport

        let backdrop = SKSpriteNode(color: GamePalette.deepOcean, size: size)
        backdrop.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        backdrop.zPosition = -100
        addChild(backdrop)

        let title = SKLabelNode(fontNamed: "Menlo-Bold")
        title.text = "TUTORIAL"
        title.fontSize = 30
        title.fontColor = GamePalette.uiLight
        title.position = CGPoint(x: size.width * 0.5, y: metrics.titleY)
        addChild(title)

        setupScrollArea(viewport: metrics.scrollViewport)
        let contentBottomY = buildPanels(using: metrics)
        maximumScrollOffset = max(0, metrics.scrollViewport.minY + 10 - contentBottomY)
        applyScrollOffset(0)
        let needsScroll = maximumScrollOffset > 1

        scrollHintLabel.text = needsScroll ? "DRAG TO SCROLL" : ""
        scrollHintLabel.fontSize = 13
        scrollHintLabel.fontColor = GamePalette.warning
        scrollHintLabel.position = CGPoint(x: size.width * 0.5, y: metrics.backButtonY + 34)
        scrollHintLabel.alpha = needsScroll ? 0.95 : 0.0
        addChild(scrollHintLabel)

        backButton.fillColor = GamePalette.surfPink.withAlphaComponent(0.94)
        backButton.strokeColor = GamePalette.uiLight
        backButton.lineWidth = 3
        backButton.position = CGPoint(x: size.width * 0.5, y: metrics.backButtonY)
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

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        if scrollViewport.contains(location) && !isBackButtonHit(at: location) {
            activeScrollTouch = touch
            lastScrollLocation = location
            didScrollDuringTouch = false
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = activeScrollTouch, touches.contains(touch) else { return }
        let location = touch.location(in: self)
        let deltaY = location.y - lastScrollLocation.y
        if abs(location.y - lastScrollLocation.y) > 2 {
            didScrollDuringTouch = true
        }
        lastScrollLocation = location
        applyScrollOffset(scrollOffset + deltaY)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let activeScrollTouch, touches.contains(activeScrollTouch) {
            self.activeScrollTouch = nil
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        if let activeScrollTouch, activeScrollTouch == touch {
            self.activeScrollTouch = nil
            if didScrollDuringTouch {
                didScrollDuringTouch = false
                return
            }
        }

        guard isBackButtonHit(at: location) else { return }

        let scene = MenuScene(size: size)
        scene.scaleMode = .resizeFill
        view?.presentScene(scene, transition: .fade(withDuration: 0.35))
    }

    private func setupScrollArea(viewport: CGRect) {
        scrollMaskNode.color = .white
        scrollMaskNode.size = viewport.size
        scrollMaskNode.position = CGPoint(x: viewport.midX, y: viewport.midY)

        scrollCropNode.maskNode = scrollMaskNode
        scrollCropNode.addChild(contentNode)
        addChild(scrollCropNode)
    }

    private func buildPanels(using metrics: LayoutMetrics) -> CGFloat {
        var currentTop = metrics.scrollViewport.maxY - 10
        let sections: [(String, [String], SKColor)] = [
            (
                "GESTURE CONTROLS",
                [
                    "Tap the left half of the lower screen to trigger a left paddle stroke.",
                    "Tap the right half of the lower screen to trigger a right paddle stroke.",
                    "Swipe right on the left side for a left J-Stroke.",
                    "Swipe left on the right side for a right J-Stroke.",
                    "Touch and hold on either side to perform a Poke on that side.",
                    "Swipe up to activate PUSH when its cooldown is ready.",
                    "Tap the upper third of the screen to pause the race."
                ],
                GamePalette.surfPink
            ),
            (
                "TURN + CONTROL MODES",
                [
                    "In AUTO mode, controls flip after you clear the buoy and start heading home.",
                    "In FIXED mode, the screen sides never change.",
                    "In ADJUSTABLE mode, use the bottom-center flip button to change the control direction yourself.",
                    "If button controls are enabled in Settings, the on-screen stroke buttons replace gestures."
                ],
                GamePalette.sunOrange
            ),
            (
                "ON-SCREEN INDICATORS",
                [
                    "Race Time shows your live time, and penalties are listed directly underneath it.",
                    "Current and Wind arrows show both direction and strength.",
                    "Speed shows canoe speed, and Stamina shows how much power the crew still has.",
                    "PADDLE, J, POKE, and PUSH flashes mean the game accepted that input.",
                    "Status messages warn about the lane, the buoy, the approaching turn, and the completed turn."
                ],
                GamePalette.success
            )
        ]

        for (title, items, accent) in sections {
            currentTop = addPanel(
                title: title,
                items: items,
                accent: accent,
                topY: currentTop,
                metrics: metrics
            )
        }

        return currentTop
    }

    private func addPanel(
        title: String,
        items: [String],
        accent: SKColor,
        topY: CGFloat,
        metrics: LayoutMetrics
    ) -> CGFloat {
        let textWidth = metrics.panelWidth - metrics.panelPadding * 2
        let wrappedItems = items.map { wrappedLines(for: "• \($0)", maxWidth: textWidth, fontSize: metrics.bodyFontSize) }
        let lineCount = wrappedItems.reduce(0) { $0 + $1.count }
        let height = metrics.headerHeight +
            CGFloat(lineCount) * metrics.lineHeight +
            CGFloat(max(0, items.count - 1)) * metrics.itemGap +
            metrics.panelPadding

        let panel = SKShapeNode(rectOf: CGSize(width: metrics.panelWidth, height: height), cornerRadius: 14)
        panel.fillColor = GamePalette.uiDark.withAlphaComponent(0.84)
        panel.strokeColor = GamePalette.uiLight
        panel.lineWidth = 4
        panel.position = CGPoint(x: metrics.scrollViewport.midX, y: topY - height * 0.5)
        contentNode.addChild(panel)

        let accentBar = SKShapeNode(rectOf: CGSize(width: metrics.panelWidth - 12, height: 8), cornerRadius: 4)
        accentBar.fillColor = accent.withAlphaComponent(0.92)
        accentBar.strokeColor = .clear
        accentBar.position = CGPoint(x: 0, y: height * 0.5 - 10)
        panel.addChild(accentBar)

        let header = SKLabelNode(fontNamed: "Menlo-Bold")
        header.text = title
        header.fontSize = 19
        header.fontColor = accent
        header.horizontalAlignmentMode = .left
        header.verticalAlignmentMode = .top
        header.position = CGPoint(x: -metrics.panelWidth * 0.5 + metrics.panelPadding, y: height * 0.5 - 24)
        panel.addChild(header)

        var lineTopY = height * 0.5 - 60
        for lines in wrappedItems {
            for line in lines {
                let label = SKLabelNode(fontNamed: "Menlo-Bold")
                label.text = line
                label.fontSize = metrics.bodyFontSize
                label.fontColor = GamePalette.uiLight
                label.horizontalAlignmentMode = .left
                label.verticalAlignmentMode = .top
                label.position = CGPoint(x: -metrics.panelWidth * 0.5 + metrics.panelPadding, y: lineTopY)
                panel.addChild(label)
                lineTopY -= metrics.lineHeight
            }
            lineTopY -= metrics.itemGap
        }

        return topY - height - metrics.panelGap
    }

    private func applyScrollOffset(_ newValue: CGFloat) {
        scrollOffset = min(maximumScrollOffset, max(0, newValue))
        contentNode.position = CGPoint(x: 0, y: scrollOffset)
    }

    private func isBackButtonHit(at location: CGPoint) -> Bool {
        let tappedNodes = nodes(at: location)
        return tappedNodes.contains(where: { $0.name == "back_button" || $0.parent?.name == "back_button" })
    }

    private func wrappedLines(for text: String, maxWidth: CGFloat, fontSize: CGFloat) -> [String] {
        let words = text.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
        guard !words.isEmpty else { return [""] }

        var lines: [String] = []
        var currentLine = words[0]

        for word in words.dropFirst() {
            let candidate = "\(currentLine) \(word)"
            if measureWidth(of: candidate, fontSize: fontSize) <= maxWidth {
                currentLine = candidate
            } else {
                lines.append(currentLine)
                currentLine = word
            }
        }

        lines.append(currentLine)
        return lines
    }

    private func measureWidth(of text: String, fontSize: CGFloat) -> CGFloat {
        let font = UIFont(name: "Menlo-Bold", size: fontSize) ??
            UIFont.monospacedSystemFont(ofSize: fontSize, weight: .bold)
        return ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }

    private func makeLayoutMetrics() -> LayoutMetrics {
        let horizontalInset = max(18, size.width * 0.06)
        let backButtonY = max(52, size.height * 0.09)
        let titleY = size.height * 0.90
        let viewportTop = titleY - 34
        let viewportBottom = backButtonY + 58
        let viewportHeight = max(180, viewportTop - viewportBottom)
        let viewport = CGRect(
            x: horizontalInset,
            y: viewportBottom,
            width: size.width - horizontalInset * 2,
            height: viewportHeight
        )
        let compactWidth = size.width < 390
        let bodyFontSize: CGFloat = compactWidth ? 13 : 14
        let lineHeight: CGFloat = compactWidth ? 19 : 20

        return LayoutMetrics(
            titleY: titleY,
            scrollViewport: viewport,
            panelWidth: min(viewport.width, 420),
            panelGap: 16,
            bodyFontSize: bodyFontSize,
            lineHeight: lineHeight,
            itemGap: 6,
            panelPadding: 18,
            headerHeight: 56,
            backButtonY: backButtonY
        )
    }
}
