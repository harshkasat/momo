/// Builds one animation frame of Momo as a `PixelGrid`.
/// A port of the design canvas's Cat board: same sprites, same timing, same 125 ms tick.
public final class CatComposer {
    public enum Kind: Sendable {
        /// The full desk scene with a sticker edge, 44 x 28. Used in the popover and alert.
        case scene
        /// Menu bar option A: the desk at menu bar height, 28 x 14.
        case bar
    }

    /// The tick wraps here; every animation period divides it.
    public static let tickCycle = 240
    /// Seconds per tick.
    public static let tickInterval = 0.125

    private var stickerCache: [Mood: PixelGrid] = [:]

    public init() {}

    /// - Parameter live: false draws the still pose (reduced motion or a static preview).
    public func grid(_ kind: Kind, mood: Mood, tick: Int, live: Bool) -> PixelGrid {
        switch kind {
        case .scene: scene(mood, tick, live)
        case .bar: bar(mood, tick, live)
        }
    }

    // MARK: Menu bar (option A)

    private struct BarPose {
        var leftDown = true
        var rightDown = true
        var screen = 0
        var blink = false
    }

    /// Happy types slowly and blinks, sigh barely moves, angry hammers.
    private func barPose(_ mood: Mood, _ t: Int, _ live: Bool) -> BarPose {
        guard live else { return BarPose() }
        switch mood {
        case .angry:
            let a = t % 2 == 0
            return BarPose(leftDown: a, rightDown: !a, screen: (t / 2) % 2)
        case .sigh:
            let k = t % 32
            return BarPose(leftDown: !(k == 5 || k == 6), rightDown: true, screen: (t / 16) % 2)
        case .happy:
            let a = (t / 4) % 2 == 0
            return BarPose(leftDown: a, rightDown: !a, screen: (t / 8) % 2, blink: t % 48 == 24 || t % 48 == 25)
        }
    }

    private func bar(_ mood: Mood, _ t: Int, _ live: Bool) -> PixelGrid {
        let pose = barPose(mood, t, live)
        var g = PixelGrid(width: 28, height: 14)
        g.put(CatSprites.miniMonitor, x: 0, y: 2)
        g.put(CatSprites.miniScreen[mood]![pose.screen], x: 2, y: 4)
        g.put(CatSprites.miniStand, x: 2, y: 10)
        g.put(CatSprites.glyph[mood]!, x: 12, y: 0)
        if pose.blink { g.dots([(15, 5, "W"), (24, 5, "W")]) }
        g.put(CatSprites.miniKeys, x: 12, y: 12)
        // A paw that is down shows, and the key under it lights up; a lifted paw leaves a gap.
        if pose.leftDown { g.dots([(15, 11, "K"), (16, 11, "K"), (15, 12, "b"), (16, 12, "b")]) }
        if pose.rightDown { g.dots([(23, 11, "K"), (24, 11, "K"), (23, 12, "b"), (24, 12, "b")]) }
        g.put(CatSprites.miniDesk, x: 0, y: 13)
        return g
    }

    // MARK: Scene

    private struct ScenePose {
        var pawL = 17
        var pawR = 17
        var mugDx = 0
        var blink = false
        var screen = 0
        var fx: [(Int, Int, Character)] = []
    }

    private func scenePose(_ mood: Mood, _ t: Int, _ live: Bool) -> ScenePose {
        var f = ScenePose()
        switch mood {
        case .angry:
            let a = t % 2 == 0
            f.pawL = a ? 15 : 17
            f.pawR = a ? 17 : 15
            f.mugDx = t % 8 < 4 ? t % 2 : 0
            f.screen = (t / 2) % 2
            if t % 6 < 4 { f.fx = [(37, 2, "A"), (39, 2, "A"), (38, 3, "A"), (37, 4, "A"), (39, 4, "A")] }
        case .sigh:
            let k = t % 24
            if k == 3 || k == 4 { f.pawL = 16 }
            f.screen = (t / 8) % 2
            if !live || (15...19).contains(k) {
                f.fx = [(16, 11, "S"), (17, 11, "S"), (16, 12, "S"), (17, 12, "S"), (18, 12, "S"), (17, 13, "S")]
            } else if (12...14).contains(k) {
                f.fx = [(18, 12, "S"), (19, 12, "S"), (18, 13, "S")]
            }
        case .happy:
            let a = (t / 3) % 2 == 0
            f.pawL = a ? 16 : 17
            f.pawR = a ? 17 : 16
            f.blink = t % 40 == 20 || t % 40 == 21
            f.screen = (t / 4) % 2
            f.fx = (t / 5) % 2 == 0
                ? [(35, 14, "S"), (34, 13, "S"), (35, 12, "S")]
                : [(34, 14, "S"), (35, 13, "S"), (34, 12, "S")]
        }
        return f
    }

    /// Back to front: tail, body, head, desk, monitor, keyboard, mug, paws.
    private func layers(_ g: inout PixelGrid, _ mood: Mood, _ f: ScenePose) {
        if mood == .angry { g.put(CatSprites.tailPuff, x: 36, y: 7) } else { g.put(CatSprites.tail, x: 37, y: 8) }
        g.put(CatSprites.body, x: 20, y: 13)
        g.put(CatSprites.head[mood]!, x: 20, y: mood == .sigh ? 2 : 1)
        if f.blink { g.dots([(23, 7, "W"), (31, 7, "G"), (22, 8, "K"), (32, 8, "K")]) }
        g.put(CatSprites.desk, x: 1, y: 22)
        g.put(CatSprites.stand, x: 5, y: 19)
        g.put(CatSprites.monitor, x: 2, y: 7)
        g.put(CatSprites.screen[mood]![f.screen], x: 4, y: 9)
        g.put(CatSprites.keyboard, x: 15, y: 19)
        g.put(CatSprites.mug, x: 33 + f.mugDx, y: 16)
        g.put(CatSprites.paw, x: 18, y: f.pawL)
        g.put(CatSprites.paw, x: 23, y: f.pawR)
    }

    /// The white sticker edge: every cell the drawing ever covers, plus one cell around it.
    /// Worked out once per mood so the edge does not flicker as the paws move.
    private func sticker(_ mood: Mood) -> PixelGrid {
        if let cached = stickerCache[mood] { return cached }
        var union = PixelGrid(width: 44, height: 28)
        for y in mood == .angry ? [15, 17] : [16, 17] {
            layers(&union, mood, ScenePose(pawL: y, pawR: y))
        }
        if mood == .angry { layers(&union, mood, ScenePose(pawL: 17, pawR: 17, mugDx: 1)) }
        var edge = PixelGrid(width: 44, height: 28)
        for y in 0..<28 {
            for x in 0..<44 {
                var hit = false
                for dy in -1...1 where !hit {
                    for dx in -1...1 where !hit {
                        let nx = x + dx, ny = y + dy
                        if nx >= 0, nx < 44, ny >= 0, ny < 28, union[nx, ny] != PixelGrid.empty { hit = true }
                    }
                }
                if hit { edge[x, y] = "F" }
            }
        }
        stickerCache[mood] = edge
        return edge
    }

    private func scene(_ mood: Mood, _ t: Int, _ live: Bool) -> PixelGrid {
        let f = scenePose(mood, t, live)
        var g = PixelGrid(width: 44, height: 28)
        layers(&g, mood, f)
        let edge = sticker(mood)
        for y in 0..<28 {
            for x in 0..<44 where g[x, y] == PixelGrid.empty && edge[x, y] == "F" {
                g[x, y] = "F"
            }
        }
        g.dots(f.fx)
        return g
    }
}
