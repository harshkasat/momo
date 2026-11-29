import AppKit
import MomoCore

/// Turns a `PixelGrid` into a crisp `NSImage`: one filled square per cell, no smoothing.
@MainActor
final class PixelImageRenderer {
    private let palette: CatPalette

    init(palette: CatPalette) {
        self.palette = palette
    }

    func image(_ grid: PixelGrid, mood: Mood, pointsPerCell: CGFloat) -> NSImage {
        let size = NSSize(width: CGFloat(grid.width) * pointsPerCell, height: CGFloat(grid.height) * pointsPerCell)
        let palette = palette
        // The drawing handler runs at the screen's scale, so the squares stay sharp on Retina.
        let image = NSImage(size: size, flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.setShouldAntialias(false)
            for y in 0..<grid.height {
                for x in 0..<grid.width {
                    guard let rgb = palette.rgb(for: grid[x, y], mood: mood) else { continue }
                    context.setFillColor(Self.cgColor(rgb))
                    context.fill(CGRect(x: CGFloat(x) * pointsPerCell, y: CGFloat(y) * pointsPerCell,
                                        width: pointsPerCell, height: pointsPerCell))
                }
            }
            return true
        }
        image.isTemplate = false
        return image
    }

    private nonisolated static func cgColor(_ rgb: UInt32) -> CGColor {
        CGColor(srgbRed: CGFloat((rgb >> 16) & 0xFF) / 255,
                green: CGFloat((rgb >> 8) & 0xFF) / 255,
                blue: CGFloat(rgb & 0xFF) / 255,
                alpha: 1)
    }
}
