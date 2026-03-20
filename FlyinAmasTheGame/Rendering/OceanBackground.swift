import SpriteKit

final class OceanBackground: SKNode {
    private struct TileSlot {
        let node: SKSpriteNode
        let column: Int
        let row: Int
    }

    private let tileSize = CGSize(width: 192, height: 192)
    private var sceneSize: CGSize
    private var tiles: [TileSlot] = []
    private var animationClock: CGFloat = 0

    init(sceneSize: CGSize) {
        self.sceneSize = sceneSize
        super.init()
        rebuildTiles()

        isUserInteractionEnabled = false
        update(cameraPosition: .zero, dt: 0)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func resize(to sceneSize: CGSize) {
        guard self.sceneSize != sceneSize else { return }
        self.sceneSize = sceneSize
        rebuildTiles()
    }

    func update(cameraPosition: CGPoint, dt: CGFloat) {
        animationClock += dt
        let frame = Int((animationClock * 5).truncatingRemainder(dividingBy: 4))
        let texture = Self.makeTileTexture(frame: frame)
        let originX = floor((cameraPosition.x - sceneSize.width * 0.5) / tileSize.width) * tileSize.width - tileSize.width
        let originY = floor((cameraPosition.y - sceneSize.height * 0.5) / tileSize.height) * tileSize.height - tileSize.height

        for tile in tiles {
            tile.node.texture = texture
            tile.node.size = tileSize
            let worldX = originX + CGFloat(tile.column) * tileSize.width
            let worldY = originY + CGFloat(tile.row) * tileSize.height
            tile.node.position = CGPoint(x: worldX, y: worldY)
        }
    }

    private func rebuildTiles() {
        tiles.forEach { $0.node.removeFromParent() }
        tiles.removeAll()

        let cols = Int(ceil(sceneSize.width / tileSize.width)) + 3
        let rows = Int(ceil(sceneSize.height / tileSize.height)) + 5

        for r in 0..<rows {
            for c in 0..<cols {
                let tile = SKSpriteNode(texture: Self.makeTileTexture(frame: 0))
                tile.size = tileSize
                tile.anchorPoint = CGPoint(x: 0, y: 0)
                tile.zPosition = -100
                addChild(tile)
                tiles.append(TileSlot(node: tile, column: c, row: r))
            }
        }
    }

    private static func makeTileTexture(frame: Int) -> SKTexture {
        PixelArtGenerator.texture(size: CGSize(width: 64, height: 64)) { ctx, _ in
            let colors = [GamePalette.deepOcean, GamePalette.oceanA, GamePalette.oceanB, GamePalette.oceanA]
            ctx.setFillColor(colors[frame].cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: 64, height: 64))

            ctx.setFillColor(GamePalette.deepOcean.withAlphaComponent(0.28).cgColor)
            ctx.fill(CGRect(x: 0, y: 8 + CGFloat(frame % 4) * 6, width: 64, height: 6))
            ctx.fill(CGRect(x: 0, y: 34 + CGFloat((frame + 2) % 4) * 3, width: 64, height: 4))

            ctx.setFillColor(GamePalette.oceanB.withAlphaComponent(0.60).cgColor)
            ctx.fill(CGRect(x: 0, y: 16 + CGFloat((frame + 1) % 4) * 5, width: 64, height: 5))
            ctx.fill(CGRect(x: 0, y: 46 + CGFloat(frame % 3) * 3, width: 64, height: 3))

            ctx.setFillColor(GamePalette.foam.withAlphaComponent(0.65).cgColor)
            for x in stride(from: frame * 4, to: 64, by: 12) {
                ctx.fill(CGRect(x: x, y: 12 + (x % 6), width: 6, height: 2))
                ctx.fill(CGRect(x: (x + 5) % 64, y: 25 + ((x + frame) % 5), width: 8, height: 2))
                ctx.fill(CGRect(x: (x + 9) % 64, y: 40 + ((x + 2) % 4), width: 7, height: 2))
                ctx.fill(CGRect(x: (x + 2) % 64, y: 54 + ((x + frame) % 3), width: 5, height: 1))
            }
        }
    }
}
