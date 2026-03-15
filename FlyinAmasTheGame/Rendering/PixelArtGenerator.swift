import SpriteKit

final class PixelArtGenerator {
    static func texture(size: CGSize, draw: (_ ctx: CGContext, _ scale: CGFloat) -> Void) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            let ctx = context.cgContext
            ctx.interpolationQuality = .none
            draw(ctx, 1)
        }
        let texture = SKTexture(image: image)
        texture.filteringMode = .nearest
        return texture
    }

    static func filledTexture(size: CGSize, color: UIColor) -> SKTexture {
        texture(size: size) { ctx, _ in
            ctx.setFillColor(color.cgColor)
            ctx.fill(CGRect(origin: .zero, size: size))
        }
    }
}
