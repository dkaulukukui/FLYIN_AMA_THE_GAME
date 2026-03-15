import SpriteKit
import UIKit

final class CanoeSprite: SKNode {
    private static let craftTextureName = "canoe_reference"

    let shadow: SKSpriteNode
    let craft: SKSpriteNode
    let wake: SKSpriteNode
    private var shakePhase: CGFloat = 0

    override init() {
        self.shadow = SKSpriteNode(texture: CanoeSprite.makeShadowTexture())
        self.craft = SKSpriteNode(texture: CanoeSprite.makeCraftTexture())
        self.wake = SKSpriteNode(texture: CanoeSprite.makeWakeTexture())
        super.init()
        setup()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setup() {
        shadow.size = CGSize(width: 88, height: 26)
        craft.size = CGSize(width: 84, height: 150)
        wake.setScale(1.9)

        shadow.position = CGPoint(x: -3, y: -6)
        shadow.alpha = 0.45
        shadow.zPosition = -2
        addChild(shadow)

        wake.position = CGPoint(x: 10, y: -66)
        wake.zPosition = -1
        addChild(wake)

        craft.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        addChild(craft)
    }

    func sync(with state: CanoePhysics.State) {
        position = state.position
        zRotation = -state.heading

        wake.yScale = max(1.4, state.speed / 1.2 * 1.9)
        wake.xScale = max(1.5, (0.92 + abs(state.lateralDrift) * 0.11) * 1.9)
        wake.alpha = min(0.85, 0.26 + state.speed * 0.24)

        shakePhase += 0.2
        let instabilityOffset = sin(shakePhase * 14) * state.instability * 1.8
        craft.position.x = instabilityOffset
        shadow.position.x = -3 + instabilityOffset * 0.35
        shadow.alpha = 0.35 + min(0.25, state.speed * 0.08)
    }

    func pulseStroke(side: CanoeSide) {
        let dx: CGFloat = side == .left ? -30 : 24
        let splash = SKSpriteNode(texture: Self.makeSplashTexture())
        splash.setScale(2.0)
        splash.position = CGPoint(x: dx, y: -26)
        addChild(splash)
        splash.run(.sequence([
            .group([
                .moveBy(x: dx * 0.45, y: -12, duration: 0.18),
                .fadeOut(withDuration: 0.18),
                .scale(to: 2.8, duration: 0.18)
            ]),
            .removeFromParent()
        ]))
    }

    private static func makeCraftTexture() -> SKTexture {
        if let image = UIImage(named: craftTextureName) {
            let texture = SKTexture(image: image)
            texture.filteringMode = .linear
            return texture
        }

        let texture = PixelArtGenerator.texture(size: CGSize(width: 28, height: 64)) { ctx, _ in
            ctx.setFillColor(GamePalette.uiDark.cgColor)
            ctx.fill(CGRect(x: 12, y: 1, width: 4, height: 62))
            ctx.setFillColor(GamePalette.uiLight.cgColor)
            ctx.fill(CGRect(x: 13, y: 2, width: 2, height: 60))
            ctx.setFillColor(GamePalette.canoeWood.cgColor)
            ctx.fill(CGRect(x: 8, y: 10, width: 4, height: 44))
            ctx.setFillColor(GamePalette.buoy.cgColor)
            ctx.fill(CGRect(x: 3, y: 18, width: 3, height: 28))
            ctx.setFillColor(GamePalette.warning.cgColor)
            ctx.fill(CGRect(x: 5, y: 19, width: 9, height: 2))
            ctx.fill(CGRect(x: 5, y: 43, width: 9, height: 2))
        }
        texture.filteringMode = .linear
        return texture
    }

    private static func makeWakeTexture() -> SKTexture {
        PixelArtGenerator.texture(size: CGSize(width: 18, height: 26)) { ctx, _ in
            ctx.setFillColor(GamePalette.foam.withAlphaComponent(0.70).cgColor)
            ctx.fill(CGRect(x: 7, y: 18, width: 4, height: 3))
            ctx.fill(CGRect(x: 5, y: 14, width: 8, height: 3))
            ctx.fill(CGRect(x: 3, y: 10, width: 12, height: 2))
            ctx.fill(CGRect(x: 2, y: 6, width: 14, height: 2))
            ctx.fill(CGRect(x: 0, y: 2, width: 18, height: 2))
            ctx.setFillColor(GamePalette.oceanB.withAlphaComponent(0.35).cgColor)
            ctx.fill(CGRect(x: 4, y: 22, width: 10, height: 1))
        }
    }

    private static func makeSplashTexture() -> SKTexture {
        PixelArtGenerator.texture(size: CGSize(width: 6, height: 6)) { ctx, _ in
            ctx.setFillColor(GamePalette.foam.cgColor)
            ctx.fill(CGRect(x: 2, y: 0, width: 2, height: 1))
            ctx.fill(CGRect(x: 1, y: 1, width: 4, height: 1))
            ctx.fill(CGRect(x: 0, y: 2, width: 6, height: 1))
            ctx.fill(CGRect(x: 1, y: 3, width: 4, height: 1))
            ctx.fill(CGRect(x: 2, y: 4, width: 2, height: 1))
        }
    }

    private static func makeShadowTexture() -> SKTexture {
        PixelArtGenerator.texture(size: CGSize(width: 94, height: 32)) { ctx, _ in
            ctx.setFillColor(GamePalette.panelShadow.cgColor)
            ctx.fillEllipse(in: CGRect(x: 8, y: 8, width: 78, height: 16))
            ctx.fillEllipse(in: CGRect(x: 0, y: 11, width: 94, height: 10))
        }
    }
}
