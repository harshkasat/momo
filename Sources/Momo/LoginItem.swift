import ServiceManagement

/// "Open at login", through the system's own login items list.
/// Works best when Momo lives in a stable place such as ~/Applications (see scripts/bundle.sh --install).
@MainActor
final class LoginItem {
    var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    func set(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("Momo: could not change the login item: \(error)")
        }
    }
}
