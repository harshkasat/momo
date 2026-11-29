/// Processes Momo must never offer to quit. Shared by the catalog (no cross) and the terminator (refuses).
public struct ProtectedProcessList: Sendable {
    private static let protectedNames: Set<String> = [
        "Finder", "Dock", "loginwindow", "WindowServer", "SystemUIServer",
        "ControlCenter", "NotificationCenter", "Spotlight",
    ]
    private static let protectedPrefixes = ["/System/", "/usr/libexec/", "/usr/sbin/", "/sbin/", "/bin/"]

    private let ownUID: UInt32
    private let ownPID: Int32

    public init(ownUID: UInt32, ownPID: Int32) {
        self.ownUID = ownUID
        self.ownPID = ownPID
    }

    public func isProtected(_ p: ProcessSnapshot) -> Bool {
        if p.pid == ownPID || p.uid != ownUID || p.pid <= 1 { return true }
        if Self.protectedPrefixes.contains(where: { p.path.hasPrefix($0) }) { return true }
        let name = p.path.split(separator: "/").last.map(String.init) ?? ""
        return Self.protectedNames.contains(name)
    }
}
