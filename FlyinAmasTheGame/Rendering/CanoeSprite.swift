import SpriteKit

final class CanoeSprite: SKNode {
    let hull = SKSpriteNode(texture: PixelArtGenerator.filledTexture(size: CGSize(width: 18, height: 72), color: GamePalette.canoeWood))
    let ama = SKSpriteNode(texture: PixelArtGenerator.filledTexture(size: CGSize(width: 8, height: 54), color: GamePalette.ama))
    let wake = SKSpriteNode(texture: PixelArtGenerator.filledTexture(size: CGSize(width: 14, height: 36), color: GamePalette.foam.withAlphaComponent(0.35)))
    private var paddlers: [SKSpriteNode] = []
    private var shakePhase: CGFloat = 0

    override init() {
        super.init()
        setup()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setup() {
        wake.position = CGPoint(x: 0, y: -46)
        wake.zPosition = -1
        addChild(wake)

        hull.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        addChild(hull)

        ama.position = CGPoint(x: -16, y: 0)
        addChild(ama)

        for y in stride(from: -24, through: 24, by: 10) {
            let paddler = SKSpriteNode(texture: PixelArtGenerator.filledTexture(size: CGSize(width: 6, height: 6), color: GamePalette.uiLight))
            paddler.position = CGPoint(x: y % 20 == 0 ? -3 : 3, y: CGFloat(y))
            paddlers.append(paddler)
            addChild(paddler)
        }

        for y in [-18, 18] {
            let iako = SKSpriteNode(texture: PixelArtGenerator.filledTexture(size: CGSize(width: 18, height: 2), color: GamePalette.uiLight))
            iako.position = CGPoint(x: -8, y: CGFloat(y))
            addChild(iako)
        }
    }

    func sync(with state: CanoePhysics.State) {
        position = state.position
        zRotation = -state.heading
        wake.yScale = max(0.7, state.speed / 4.0)
        wake.xScale = max(0.7, 0.8 + abs(state.lateralDrift) * 0.08)
        wake.alpha = min(0.9, 0.25 + state.speed * 0.1)

        shakePhase += 0.2
        let instabilityOffset = sin(shakePhase * 18) * state.instability * 2.5
        hull.position.x = instabilityOffset
        ama.position.x = -16 + instabilityOffset * 0.5
    }

    func pulseStroke(side: CanoeSide) {
        let dx: CGFloat = (side == .left ? -8 : 8)
        let splash = SKSpriteNode(texture: PixelArtGenerator.filledTexture(size: CGSize(width: 6, height: 6), color: GamePalette.foam))
        splash.position = CGPoint(x: dx, y: -28)
        addChild(splash)
        splash.run(.sequence([
            .group([.moveBy(x: dx * 0.8, y: -12, duration: 0.18), .fadeOut(withDuration: 0.18), .scale(to: 1.8, duration: 0.18)]),
            .removeFromParent()
        ]))
    }
}
