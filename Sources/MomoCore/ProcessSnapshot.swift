/// One running process as the kernel reports it.
public struct ProcessSnapshot: Sendable, Equatable {
    public var pid: Int32
    public var parentPID: Int32
    public var uid: UInt32
    /// Full path of the executable.
    public var path: String
    /// argv[0], which carries a process title such as "next-server (v16.4.1)". Nil when unreadable.
    public var title: String?
    /// Activity Monitor's "Memory" (`ri_phys_footprint`, includes compressed and swapped pages).
    /// Nil for processes of other users and root, which cannot be read without special rights.
    public var footprintBytes: UInt64?

    public init(pid: Int32, parentPID: Int32, uid: UInt32, path: String, title: String? = nil,
                footprintBytes: UInt64?) {
        self.pid = pid
        self.parentPID = parentPID
        self.uid = uid
        self.path = path
        self.title = title
        self.footprintBytes = footprintBytes
    }
}

/// Where process snapshots come from. The system source in the app; fixed lists in tests.
public protocol ProcessSource: Sendable {
    func snapshot() -> [ProcessSnapshot]
}
