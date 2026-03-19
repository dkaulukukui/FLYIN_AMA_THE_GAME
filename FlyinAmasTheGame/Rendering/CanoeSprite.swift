import SpriteKit
import UIKit

final class CanoeSprite: SKNode {
    private static let craftTextureName = "canoe_reference"
    private static let craftTextureCropRect = CGRect(x: 0.24, y: 0.08, width: 0.48, height: 0.84)

    let craft: SKSpriteNode
    private var shakePhase: CGFloat = 0

    override init() {
        self.craft = SKSpriteNode(texture: CanoeSprite.makeCraftTexture())
        super.init()
        setup()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setup() {
        craft.size = CGSize(width: 106, height: 193)
        craft.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        addChild(craft)
    }

    func sync(with state: CanoePhysics.State) {
        position = state.position
        zRotation = -state.heading

        shakePhase += 0.2
        let instabilityOffset = sin(shakePhase * 14) * state.instability * 1.8
        craft.position.x = instabilityOffset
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
            let fullTexture = SKTexture(image: image)
            let texture = SKTexture(rect: craftTextureCropRect, in: fullTexture)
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
}
