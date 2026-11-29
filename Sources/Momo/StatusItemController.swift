import AppKit
import SwiftUI
import MomoCore

/// Owns the menu bar item and its popover.
/// Click opens or closes the popover. Option-click cycles a debug mood override: sigh, angry, happy, then off.
@MainActor
final class StatusItemController: NSObject, NSPopoverDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    private let model: PopoverModel
    private let processList: ProcessListController
    private let barAnimator: CatAnimator
    private let sceneAnimator: CatAnimator

    private var measuredMood: Mood = .happy
    private var debugOverride: Mood?

    init(model: PopoverModel, processList: ProcessListController, composer: CatComposer, renderer: PixelImageRenderer) {
        self.model = model
        self.processList = processList
        // The scene and the menu bar keep separate tick counts, so each gets its own animator.
        barAnimator = CatAnimator(kind: .bar, pointsPerCell: 1, composer: composer, renderer: renderer) { _ in }
        sceneAnimator = CatAnimator(kind: .scene, pointsPerCell: 3, composer: CatComposer(), renderer: renderer) { _ in }
        super.init()
        barAnimator.onFrameHandler = { [weak self] image in self?.statusItem.button?.image = image }
        sceneAnimator.onFrameHandler = { [weak self] image in self?.model.scene = image }

        popover.behavior = .transient
        popover.delegate = self
        let host = NSHostingController(rootView: PopoverView(model: model))
        // The popover follows the content's own size as rows come and go.
        host.sizingOptions = [.preferredContentSize]
        popover.contentViewController = host

        if let button = statusItem.button {
            button.target = self
            button.action = #selector(togglePopover(_:))
            button.imagePosition = .imageOnly
        }
        applyMood()
    }

    func start() {
        barAnimator.start()
    }

    /// A new reading and the mood the machine settled on.
    func show(reading: MemoryReading, mood: Mood) {
        model.reading = reading
        measuredMood = mood
        applyMood()
    }

    private func applyMood() {
        let mood = debugOverride ?? measuredMood
        barAnimator.mood = mood
        sceneAnimator.mood = mood
        model.mood = mood
        model.debugOverride = debugOverride
        statusItem.button?.setAccessibilityLabel("Momo. \(mood.statusLine).")
    }

    /// Opens the popover, for example from a click on the alert.
    func openPopover() {
        guard !popover.isShown, let button = statusItem.button else { return }
        sceneAnimator.start()
        processList.start()
        // A menu bar app is not active by itself, so clicks in other apps would never reach the popover.
        // Activating Momo makes the popover key (Esc closes it, colours look active), and the monitor
        // closes it on any click outside, in any app.
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        // Activation is cooperative since macOS 14 and can land after the popover appears, leaving it
        // inactive (lighter glass, grey switch) until the first click inside. Make its window key directly.
        popover.contentViewController?.view.window?.makeKey()
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) {
            [weak self] _ in
            MainActor.assumeIsolated { self?.popover.performClose(nil) }
        }
    }

    private var outsideClickMonitor: Any?

    @objc private func togglePopover(_ sender: NSStatusBarButton) {
        if NSEvent.modifierFlags.contains(.option) {
            debugOverride = switch debugOverride {
            case nil: .sigh
            case .sigh: .angry
            case .angry: .happy
            case .happy: nil
            }
            applyMood()
            return
        }
        // The scene and the process scan only run while they can be seen.
        if popover.isShown { popover.performClose(sender) } else { openPopover() }
    }

    func popoverDidClose(_ notification: Notification) {
        sceneAnimator.stop()
        processList.stop()
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }
}
