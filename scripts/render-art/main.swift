// Renders docs/menubar.gif: the menu bar cat in its three moods, animated, drawn by the app's own
// CatComposer so it matches the real menu bar pixel for pixel. Run scripts/render-art.sh.
import AppKit
import ImageIO
import UniformTypeIdentifiers

let output = CommandLine.arguments.dropFirst().first ?? "docs/menubar.gif"
let cell: CGFloat = 6
let panelWidth: CGFloat = 300
let height: CGFloat = 170
let moods: [(Mood, String)] = [(.happy, "All good"), (.sigh, "Getting tight"), (.angry, "Time to free some memory")]
let palette = CatPalette()
let composers = moods.map { _ in CatComposer() }
let frames = 48  // the longest loop (happy's blink) is 48 ticks

func rgb(_ v: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
            blue: CGFloat(v & 0xFF) / 255, alpha: 1)
}

func frame(_ tick: Int) -> CGImage {
    let width = Int(panelWidth * CGFloat(moods.count))
    let ctx = CGContext(data: nil, width: width, height: Int(height), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setShouldAntialias(false)
    // A dark menu bar strip.
    ctx.setFillColor(rgb(0x1E1F24))
    ctx.fill(CGRect(x: 0, y: 0, width: CGFloat(width), height: height))
    ctx.setFillColor(rgb(0x2C2D33))
    ctx.fill(CGRect(x: 0, y: 44, width: CGFloat(width), height: height - 44))

    for (i, (mood, label)) in moods.enumerated() {
        let grid = composers[i].grid(.bar, mood: mood, tick: tick, live: true)
        let ox = CGFloat(i) * panelWidth + (panelWidth - CGFloat(grid.width) * cell) / 2
        let top = height - 26
        for y in 0..<grid.height {
            for x in 0..<grid.width {
                guard let c = palette.rgb(for: grid[x, y], mood: mood) else { continue }
                ctx.setFillColor(rgb(c))
                ctx.fill(CGRect(x: ox + CGFloat(x) * cell, y: top - CGFloat(y + 1) * cell, width: cell, height: cell))
            }
        }
        // Label under each cat.
        let ns = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = ns
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 15, weight: .medium),
            .foregroundColor: NSColor(white: 0.92, alpha: 1),
        ]
        let text = NSAttributedString(string: label, attributes: attrs)
        let size = text.size()
        text.draw(at: CGPoint(x: CGFloat(i) * panelWidth + (panelWidth - size.width) / 2, y: 14))
        NSGraphicsContext.restoreGraphicsState()
    }
    return ctx.makeImage()!
}

let url = URL(fileURLWithPath: output)
let gif = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, frames, nil)!
CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
let delay = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: CatComposer.tickInterval]] as CFDictionary
for tick in 0..<frames { CGImageDestinationAddImage(gif, frame(tick), delay) }
CGImageDestinationFinalize(gif)
print("Wrote \(output)")
