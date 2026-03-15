import SpriteKit

final class OceanBackground: SKNode {
    private let tileSize = CGSize(width: 64, height: 64)
    private var tiles: [SKSpriteNode] = []
    private var animationClock: CGFloat = 0

    init(sceneSize: CGSize) {
        super.init()
        let cols = Int(ceil(sceneSize.width / tileSize.width)) + 3
        let rows = Int(ceil(sceneSize.height / tileSize.height)) + 5

        for r in 0..<rows {
            for c in 0..<cols {
                let tile = SKSpriteNode(texture: Self.makeTileTexture(frame: 0))
                tile.anchorPoint = CGPoint(x: 0, y: 0)
                tile.position = CGPoint(x: CGFloat(c) * tileSize.width - sceneSize.width * 0.5, y: CGFloat(r) * tileSize.height - sceneSize.height * 0.5)
                tile.zPosition = -50
                addChild(tile)
                tiles.append(tile)
            }
        }
        
        isUserInteractionEnabled = false
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(cameraPosition: CGPoint, dt: CGFloat) {
        animationClock += dt
        let frame = Int((animationClock * 4).truncatingRemainder(dividingBy: 3))
        let texture = Self.makeTileTexture(frame: frame)

        for tile in tiles {
            tile.texture = texture
            let worldX = floor((cameraPosition.x + tile.position.x) / tileSize.width) * tileSize.width
            let worldY = floor((cameraPosition.y + tile.position.y) / tileSize.height) * tileSize.height
            tile.position = CGPoint(x: worldX - cameraPosition.x, y: worldY - cameraPosition.y)
        }
    }

    private static func makeTileTexture(frame: Int) -> SKTexture {
        PixelArtGenerator.texture(size: CGSize(width: 64, height: 64)) { ctx, _ in
            let colors = [GamePalette.deepOcean, GamePalette.oceanA, GamePalette.oceanB]
            ctx.setFillColor(colors[frame].cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            ctx.setFillColor(GamePalette.foam.withAlphaComponent(0.14).cgColor)
            for i in stride(from: frame * 4, to: 64, by: 12) {
                ctx.fill(CGRect(x: i, y: 10 + (i % 8), width: 8, height: 2))
                ctx.fill(CGRect(x: (i + 16) % 64, y: 36 + ((i + frame) % 6), width: 12, height: 2))
            }
        }
    }
}
