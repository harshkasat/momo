import Darwin

/// Lists every process with its parent, owner, path and memory footprint.
/// A scan takes a few milliseconds; Momo only runs it while the popover is open.
public struct SystemProcessSource: ProcessSource {
    public init() {}

    public func snapshot() -> [ProcessSnapshot] {
        let estimate = proc_listallpids(nil, 0)
        guard estimate > 0 else { return [] }
        var pids = [pid_t](repeating: 0, count: Int(estimate) + 64)
        let count = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        guard count > 0 else { return [] }

        return pids.prefix(Int(count)).compactMap { pid in
            guard pid > 0, let info = Self.bsdInfo(pid) else { return nil }
            let path = Self.path(pid)
            let footprint = Self.footprint(pid)
            // argv[0] only matters for loose processes (dev servers and such); app rows use the bundle name.
            let title = footprint != nil && !path.contains(".app/") ? Self.argv0(pid) : nil
            return ProcessSnapshot(pid: pid, parentPID: Int32(info.pbi_ppid), uid: info.pbi_uid, path: path,
                                   title: title, footprintBytes: footprint)
        }
    }

    private static func bsdInfo(_ pid: pid_t) -> proc_bsdinfo? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        return proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size ? info : nil
    }

    private static func path(_ pid: pid_t) -> String {
        var buffer = [UInt8](repeating: 0, count: 4096)
        let length = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        guard length > 0 else { return "" }
        return String(decoding: buffer.prefix(Int(length)), as: UTF8.self)
    }

    private static func footprint(_ pid: pid_t) -> UInt64? {
        var usage = rusage_info_v4()
        let result = withUnsafeMutablePointer(to: &usage) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(pid, RUSAGE_INFO_V4, $0)
            }
        }
        return result == 0 ? usage.ri_phys_footprint : nil
    }

    /// argv[0] from KERN_PROCARGS2: argc, the exec path, padding, then argv[0].
    private static func argv0(_ pid: pid_t) -> String? {
        var mib: [Int32] = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0, size > 4 else { return nil }
        var buffer = [UInt8](repeating: 0, count: size)
        guard sysctl(&mib, 3, &buffer, &size, nil, 0) == 0, size > 4 else { return nil }
        var i = 4
        while i < size, buffer[i] != 0 { i += 1 }
        while i < size, buffer[i] == 0 { i += 1 }
        var j = i
        while j < size, buffer[j] != 0 { j += 1 }
        guard j > i else { return nil }
        return String(decoding: buffer[i..<j], as: UTF8.self)
    }
}
