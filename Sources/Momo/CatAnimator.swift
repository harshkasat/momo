import AppKit
import MomoCore

/// Drives Momo's frames on a 125 ms tick and hands out a new image only when the frame really changed.
/// Stops when reduced motion is on.
@MainActor
final class CatAnimator {
    private let composer: CatComposer
    private let renderer: PixelImageRenderer
    private let kind: CatComposer.Kind
    private let pointsPerCell: CGFloat
    /// Receives each new frame. Set by the owner after init, so the owner can capture itself.
    var onFrameHandler: (NSImage) -> Void

    private var timer: Timer?
    private var tick = 0
    private var lastGrid: PixelGrid?

    var mood: Mood = .happy {
        didSet { if mood != oldValue { lastGrid = nil; draw() } }
    }

    init(kind: CatComposer.Kind, pointsPerCell: CGFloat, composer: CatComposer, renderer: PixelImageRenderer,
         onFrame: @escaping (NSImage) -> Void) {
        self.kind = kind
        self.pointsPerCell = pointsPerCell
        self.composer = composer
        self.renderer = renderer
        onFrameHandler = onFrame
    }

    private var live: Bool { !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    func start() {
        draw()
        guard live, timer == nil else { return }
        // ponytail: one fixed 125 ms tick for every mood; happy only changes every 4th tick, so most ticks
        // redraw nothing. Slow the timer per mood if Instruments shows the tick itself costs CPU.
        let timer = Timer(timeInterval: CatComposer.tickInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.advance() }
        }
        timer.tolerance = 0.03
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func advance() {
        tick = (tick + 1) % CatComposer.tickCycle
        draw()
    }

    private func draw() {
        let grid = composer.grid(kind, mood: mood, tick: tick, live: live)
        guard grid != lastGrid else { return }
        lastGrid = grid
        onFrameHandler(renderer.image(grid, mood: mood, pointsPerCell: pointsPerCell))
    }
}
