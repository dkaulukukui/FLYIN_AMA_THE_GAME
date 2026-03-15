import SpriteKit

final class CourseMarkers: SKNode {
    let startLine = SKNode()
    let turnBuoy = SKSpriteNode(texture: PixelArtGenerator.filledTexture(size: CGSize(width: 18, height: 24), color: GamePalette.buoy))
    private var laneBuoys: [SKSpriteNode] = []

    var level: LevelData

    init(level: LevelData) {
        self.level = level
        super.init()
        build()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func build() {
        let banner = SKSpriteNode(texture: PixelArtGenerator.filledTexture(size: CGSize(width: 140, height: 6), color: GamePalette.uiLight))
        startLine.addChild(banner)
        banner.position = .zero

        for x in [-70, 70] {
            let pole = SKSpriteNode(texture: PixelArtGenerator.filledTexture(size: CGSize(width: 6, height: 40), color: GamePalette.danger))
            pole.position = CGPoint(x: CGFloat(x), y: 0)
            startLine.addChild(pole)
        }
        addChild(startLine)

        turnBuoy.position = level.turnBuoyPosition
        addChild(turnBuoy)

        for y in stride(from: 30 as CGFloat, through: level.turnBuoyPosition.y + 20, by: 42) {
            for side in [-1, 1] {
                let buoy = SKSpriteNode(texture: PixelArtGenerator.filledTexture(size: CGSize(width: 8, height: 10), color: GamePalette.uiLight))
                buoy.position = CGPoint(x: CGFloat(side) * level.laneWidth * 0.5, y: y)
                laneBuoys.append(buoy)
                addChild(buoy)
            }
        }
    }

    func update(cameraPosition: CGPoint, time: TimeInterval) {
        position = CGPoint(x: -cameraPosition.x, y: -cameraPosition.y)
        turnBuoy.yScale = 1 + sin(time * 3) * 0.06
        turnBuoy.xScale = 1 + sin(time * 3) * 0.04
    }
}
