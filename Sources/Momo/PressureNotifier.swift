import Foundation
import MomoCore
import UserNotifications

/// Sends one alert when Momo turns angry. At most one per 30 minutes, and only again after Momo has been
/// out of angry for 5 minutes. Sigh never notifies: the cat is the signal. Clicking the alert opens the popover.
@MainActor
final class PressureNotifier: NSObject, UNUserNotificationCenterDelegate {
    var onOpen: () -> Void = {}

    private let center = UNUserNotificationCenter.current()
    private let source: any ProcessSource
    private let catalog: ProcessCatalog
    private let minimumGap: TimeInterval = 30 * 60
    private let rearmAfterCalm: TimeInterval = 5 * 60

    private var lastMood: Mood = .happy
    private var lastSent: Date?
    private var calmSince: Date?
    private var armed = true

    init(source: any ProcessSource, catalog: ProcessCatalog) {
        self.source = source
        self.catalog = catalog
        super.init()
        center.delegate = self
    }

    func requestPermission() {
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func moodChanged(to mood: Mood, usedBytes: UInt64, now: Date = Date()) {
        defer { lastMood = mood }
        if mood != .angry {
            let since = calmSince ?? now
            calmSince = since
            if now.timeIntervalSince(since) >= rearmAfterCalm { armed = true }
            return
        }
        calmSince = nil
        guard lastMood != .angry, armed else { return }
        if let lastSent, now.timeIntervalSince(lastSent) < minimumGap { return }
        armed = false
        lastSent = now
        send(top: catalog.catalog(source.snapshot(), usedBytes: usedBytes).rows.first { !$0.isProtected })
    }

    private func send(top: ProcessGroup?) {
        let content = UNMutableNotificationContent()
        content.title = "Memory is nearly full"
        content.body = top.map { "\($0.name) is using \(ByteText.gb($0.footprintBytes)). Click to see what to close." }
            ?? "Click to see what to close."
        center.add(UNNotificationRequest(identifier: "momo.angry", content: content, trigger: nil))
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        await MainActor.run { onOpen() }
    }

    /// Show the banner even though Momo is technically the active app.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
