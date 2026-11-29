import Darwin
import Foundation

/// Reads memory health from the kernel. Every value here is readable without special rights.
public struct SystemMemoryReader: MemoryReadingSource {
    public init() {}

    public func read() -> MemoryReading {
        let pageSize = UInt64(getpagesize())
        let vm = Self.vmStatistics()
        let appPages = UInt64(vm.internal_page_count) &- UInt64(vm.purgeable_count)
        let usedPages = appPages + UInt64(vm.wire_count) + UInt64(vm.compressor_page_count)

        return MemoryReading(
            time: Date(),
            pressure: PressureLevel(kernelValue: Self.int32("kern.memorystatus_vm_pressure_level") ?? 1),
            freePercent: Int(Self.int32("kern.memorystatus_level") ?? 100),
            physicalBytes: Self.uint64("hw.memsize") ?? 0,
            usedBytes: usedPages * pageSize,
            swapUsedBytes: Self.swapUsage().xsu_used,
            swapOuts: UInt64(vm.swapouts)
        )
    }

    private static func int32(_ name: String) -> Int32? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        return sysctlbyname(name, &value, &size, nil, 0) == 0 ? value : nil
    }

    private static func uint64(_ name: String) -> UInt64? {
        var value: UInt64 = 0
        var size = MemoryLayout<UInt64>.size
        return sysctlbyname(name, &value, &size, nil, 0) == 0 ? value : nil
    }

    private static func swapUsage() -> xsw_usage {
        var usage = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size
        _ = sysctlbyname("vm.swapusage", &usage, &size, nil, 0)
        return usage
    }

    private static func vmStatistics() -> vm_statistics64 {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
        _ = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        return stats
    }
}
