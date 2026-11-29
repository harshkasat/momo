import AppKit
import MomoCore

/// Quits a row. Apps get a normal quit (same as Cmd-Q, so they still ask about unsaved work);
/// loose processes get SIGTERM. Force quit is a separate, confirmed step.
@MainActor
final class ProcessTerminator {
    /// Asks the row to quit. Returns false when the row is protected and nothing was sent.
    @discardableResult
    func quit(_ row: ProcessGroup) -> Bool {
        guard !row.isProtected else { return false }
        if let app = runningApp(row) {
            return app.terminate()
        }
        signal(row, SIGTERM)
        return true
    }

    func forceQuit(_ row: ProcessGroup) {
        guard !row.isProtected else { return }
        if let app = runningApp(row), app.forceTerminate() { return }
        signal(row, SIGKILL)
    }

    func isAlive(_ row: ProcessGroup) -> Bool {
        row.pids.contains { kill($0, 0) == 0 }
    }

    private func runningApp(_ row: ProcessGroup) -> NSRunningApplication? {
        guard let bundle = row.bundlePath else { return nil }
        return NSWorkspace.shared.runningApplications.first { $0.bundleURL?.path == bundle }
    }

    private func signal(_ row: ProcessGroup, _ sig: Int32) {
        for pid in row.pids { kill(pid, sig) }
    }
}
