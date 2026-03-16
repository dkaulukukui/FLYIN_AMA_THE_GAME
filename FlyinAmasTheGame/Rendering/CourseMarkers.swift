import SpriteKit

final class CourseMarkers: SKNode {
    let startLine = SKNode()
    let turnBuoy: SKSpriteNode
    private var laneBuoys: [SKSpriteNode] = []
    private let turnBuoyHomePosition: CGPoint
    private var turnBuoyVelocity: CGVector = .zero

    var level: LevelData

    init(level: LevelData) {
        self.level = level
        self.turnBuoyHomePosition = level.turnBuoyPosition
        self.turnBuoy = SKSpriteNode(texture: CourseMarkers.makeTurnBuoyTexture())
        super.init()
        build()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func build() {
        let banner = SKSpriteNode(texture: Self.makeBannerTexture())
        banner.setScale(2.4)
        startLine.addChild(banner)
        banner.position = .zero

        for x in [-70, 70] {
            let pole = SKSpriteNode(texture: Self.makePoleTexture())
            pole.setScale(2.4)
            pole.position = CGPoint(x: CGFloat(x), y: 0)
            startLine.addChild(pole)
        }
        startLine.position = CGPoint(x: 0, y: level.startLineY)
        addChild(startLine)

        turnBuoy.position = level.turnBuoyPosition
        turnBuoy.setScale(2.5)
        addChild(turnBuoy)

        for y in stride(from: 80 as CGFloat, through: level.turnBuoyPosition.y + 80, by: 180) {
            for side in [-1, 1] {
                let buoy = SKSpriteNode(texture: Self.makeLaneBuoyTexture())
                buoy.setScale(2.3)
                buoy.position = CGPoint(x: CGFloat(side) * level.laneWidth * 0.5, y: y)
                laneBuoys.append(buoy)
                addChild(buoy)
            }
        }
    }

    var currentTurnBuoyPosition: CGPoint {
        turnBuoy.position
    }

    func applyTurnBuoyImpulse(_ impulse: CGVector) {
        turnBuoyVelocity.dx += impulse.dx
        turnBuoyVelocity.dy += impulse.dy
    }

    func update(cameraPosition: CGPoint, dt: CGFloat, time: TimeInterval) {
        let frameScale = dt * 60
        let toHome = CGVector(
            dx: turnBuoyHomePosition.x - turnBuoy.position.x,
            dy: turnBuoyHomePosition.y - turnBuoy.position.y
        )

        turnBuoyVelocity.dx += toHome.dx * GameConstants.buoyReturnStrength * frameScale
        turnBuoyVelocity.dy += toHome.dy * GameConstants.buoyReturnStrength * frameScale
        turnBuoyVelocity.dx *= max(0, 1.0 - GameConstants.buoyReturnDamping * frameScale)
        turnBuoyVelocity.dy *= max(0, 1.0 - GameConstants.buoyReturnDamping * frameScale)

        turnBuoy.position.x += turnBuoyVelocity.dx * frameScale
        turnBuoy.position.y += turnBuoyVelocity.dy * frameScale

        let offset = CGVector(
            dx: turnBuoy.position.x - turnBuoyHomePosition.x,
            dy: turnBuoy.position.y - turnBuoyHomePosition.y
        )
        let offsetLength = hypot(offset.dx, offset.dy)
        if offsetLength > GameConstants.buoyMaxOffset {
            let scale = GameConstants.buoyMaxOffset / offsetLength
            turnBuoy.position = CGPoint(
                x: turnBuoyHomePosition.x + offset.dx * scale,
                y: turnBuoyHomePosition.y + offset.dy * scale
            )
            turnBuoyVelocity.dx *= 0.7
            turnBuoyVelocity.dy *= 0.7
        }

        turnBuoy.yScale = 2.5 + sin(time * 3) * 0.14
        turnBuoy.xScale = 2.5 + sin(time * 3) * 0.10
    }

    private static func makeBannerTexture() -> SKTexture {
        PixelArtGenerator.texture(size: CGSize(width: 56, height: 8)) { ctx, _ in
            ctx.setFillColor(GamePalette.uiDark.cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: 56, height: 8))
            ctx.setFillColor(GamePalette.uiLight.cgColor)
            ctx.fill(CGRect(x: 1, y: 1, width: 54, height: 6))

            let accentColors = [GamePalette.surfPink, GamePalette.sunOrange, GamePalette.oceanA, GamePalette.warning]
            for (index, color) in accentColors.enumerated() {
                ctx.setFillColor(color.cgColor)
                ctx.fill(CGRect(x: 4 + index * 12, y: 2, width: 8, height: 4))
            }
        }
    }

    private static func makePoleTexture() -> SKTexture {
        PixelArtGenerator.texture(size: CGSize(width: 6, height: 22)) { ctx, _ in
            ctx.setFillColor(GamePalette.uiDark.cgColor)
            ctx.fill(CGRect(x: 1, y: 0, width: 4, height: 22))
            ctx.setFillColor(GamePalette.surfPink.cgColor)
            ctx.fill(CGRect(x: 2, y: 1, width: 2, height: 20))
            ctx.setFillColor(GamePalette.warning.cgColor)
            ctx.fill(CGRect(x: 2, y: 4, width: 2, height: 3))
            ctx.fill(CGRect(x: 2, y: 12, width: 2, height: 3))
        }
    }

    private static func makeTurnBuoyTexture() -> SKTexture {
        PixelArtGenerator.texture(size: CGSize(width: 12, height: 16)) { ctx, _ in
            ctx.setFillColor(GamePalette.uiDark.cgColor)
            ctx.fill(CGRect(x: 4, y: 12, width: 4, height: 4))
            ctx.fill(CGRect(x: 2, y: 2, width: 8, height: 10))
            ctx.setFillColor(GamePalette.buoy.cgColor)
            ctx.fill(CGRect(x: 3, y: 3, width: 6, height: 8))
            ctx.fill(CGRect(x: 5, y: 11, width: 2, height: 1))
            ctx.setFillColor(GamePalette.warning.cgColor)
            ctx.fill(CGRect(x: 4, y: 5, width: 4, height: 1))
            ctx.fill(CGRect(x: 4, y: 8, width: 4, height: 1))
            ctx.setFillColor(GamePalette.foam.cgColor)
            ctx.fill(CGRect(x: 5, y: 4, width: 2, height: 1))
        }
    }

    private static func makeLaneBuoyTexture() -> SKTexture {
        PixelArtGenerator.texture(size: CGSize(width: 8, height: 10)) { ctx, _ in
            ctx.setFillColor(GamePalette.uiDark.cgColor)
            ctx.fill(CGRect(x: 2, y: 0, width: 4, height: 10))
            ctx.setFillColor(GamePalette.sunOrange.cgColor)
            ctx.fill(CGRect(x: 3, y: 1, width: 2, height: 8))
            ctx.setFillColor(GamePalette.foam.cgColor)
            ctx.fill(CGRect(x: 3, y: 4, width: 2, height: 1))
        }
    }
}
