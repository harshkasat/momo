/// One row in Momo's list: an app with all its helpers, or a loose process such as a dev server.
public struct ProcessGroup: Identifiable, Equatable, Sendable {
    /// The app bundle's path, or "pid:<n>" for a loose process.
    public let id: String
    public let name: String
    public let bundlePath: String?
    public let pids: [Int32]
    public let footprintBytes: UInt64
    /// Helpers beyond the app's own process.
    public var helperCount: Int { bundlePath == nil ? 0 : max(0, pids.count - 1) }
    /// For a loose process: the app it runs inside, such as a terminal.
    public let viaApp: String?
    /// For an app: loose processes inside it that close along with it.
    public let closesProcesses: Int
    public let isProtected: Bool
}

/// The list Momo shows, plus what it could not read.
public struct CatalogResult: Equatable, Sendable {
    public let rows: [ProcessGroup]
    /// Memory in use that belongs to processes Momo cannot read (root and system), estimated.
    public let systemOtherBytes: UInt64
}

/// Groups processes into rows: everything whose executable sits inside an app bundle joins that app's row.
public struct ProcessCatalog: Sendable {
    private let protected: ProtectedProcessList
    private let maxRows: Int

    public init(protected: ProtectedProcessList, maxRows: Int = 8) {
        self.protected = protected
        self.maxRows = maxRows
    }

    /// The outermost ".app" in a path: helpers nested inside an app's Frameworks count as the app.
    public static func appBundle(of path: String) -> String? {
        guard let range = path.range(of: ".app/") else { return nil }
        return String(path[..<range.upperBound].dropLast())
    }

    private static func appName(_ bundle: String) -> String {
        let last = bundle.split(separator: "/").last.map(String.init) ?? bundle
        return last.hasSuffix(".app") ? String(last.dropLast(4)) : last
    }

    static func looseName(_ p: ProcessSnapshot) -> String {
        let name: String
        if let title = p.title, !title.isEmpty, !title.hasPrefix("/") {
            // A bare word or process title ("next-server (v16.4.1)") is what people recognise.
            name = title
        } else {
            name = p.path.split(separator: "/").last.map(String.init) ?? "pid \(p.pid)"
        }
        return isVersionNumber(name) ? toolName(fromVersionedPath: p.path) ?? name : name
    }

    private static func isVersionNumber(_ s: String) -> Bool {
        !s.isEmpty && s.allSatisfy { $0.isNumber || $0 == "." }
    }

    /// ".../claude/versions/2.1.331" names the tool "claude".
    private static func toolName(fromVersionedPath path: String) -> String? {
        let parts = path.split(separator: "/").map(String.init)
        guard parts.count >= 3 else { return nil }
        let parent = parts[parts.count - 2]
        return parent == "versions" ? parts[parts.count - 3] : parent
    }

    public func catalog(_ snapshots: [ProcessSnapshot], usedBytes: UInt64) -> CatalogResult {
        let byPID = Dictionary(snapshots.map { ($0.pid, $0) }, uniquingKeysWith: { first, _ in first })
        let readable = snapshots.filter { $0.footprintBytes != nil && !$0.path.isEmpty }

        // The nearest unprotected app above a loose process, walking up its parents.
        func hostApp(_ p: ProcessSnapshot) -> String? {
            var current = byPID[p.parentPID]
            var steps = 0
            while let ancestor = current, ancestor.pid > 1, steps < 32 {
                if let bundle = Self.appBundle(of: ancestor.path), !protected.isProtected(ancestor) { return bundle }
                current = byPID[ancestor.parentPID]
                steps += 1
            }
            return nil
        }

        struct Builder {
            var name: String
            var bundle: String?
            var pids: [Int32] = []
            var bytes: UInt64 = 0
            var via: String?
            var isProtected = false
        }
        var builders: [String: Builder] = [:]
        var closes: [String: Int] = [:]
        var readableTotal: UInt64 = 0

        for p in readable {
            let bytes = p.footprintBytes ?? 0
            readableTotal += bytes
            let bundle = Self.appBundle(of: p.path)
            let key = bundle ?? "pid:\(p.pid)"
            var b = builders[key] ?? Builder(name: bundle.map(Self.appName) ?? Self.looseName(p), bundle: bundle)
            b.pids.append(p.pid)
            b.bytes += bytes
            b.isProtected = b.isProtected || protected.isProtected(p)
            if bundle == nil {
                if let host = hostApp(p) {
                    b.via = Self.appName(host)
                    closes[host, default: 0] += 1
                } else if let parent = byPID[p.parentPID], parent.pid > 1, !parent.path.isEmpty {
                    // No app above it, e.g. an agent started by a background tool: name the tool that started it.
                    b.via = Self.looseName(parent)
                }
            }
            builders[key] = b
        }

        let rows = builders.map { key, b in
            ProcessGroup(id: key, name: b.name, bundlePath: b.bundle, pids: b.pids.sorted(),
                         footprintBytes: b.bytes, viaApp: b.via, closesProcesses: b.bundle.flatMap { closes[$0] } ?? 0,
                         isProtected: b.isProtected)
        }
        .sorted { $0.footprintBytes > $1.footprintBytes }

        return CatalogResult(rows: Array(rows.prefix(maxRows)),
                             systemOtherBytes: usedBytes > readableTotal ? usedBytes - readableTotal : 0)
    }
}
