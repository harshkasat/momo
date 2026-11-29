import Foundation

/// The kernel's own verdict on memory pressure.
public enum PressureLevel: Sendable, Equatable {
    case normal
    case warn
    case critical

    /// Maps `kern.memorystatus_vm_pressure_level` (1 normal, 2 warn, 4 critical; from XNU source).
    public init(kernelValue: Int32) {
        switch kernelValue {
        case 4...: self = .critical
        case 2...: self = .warn
        default: self = .normal
        }
    }
}

/// One snapshot of the Mac's memory health.
public struct MemoryReading: Sendable, Equatable {
    public var time: Date
    public var pressure: PressureLevel
    /// `kern.memorystatus_level`: the free percentage `memory_pressure` prints.
    public var freePercent: Int
    public var physicalBytes: UInt64
    /// Activity Monitor's "Memory Used": app memory + wired + compressed.
    public var usedBytes: UInt64
    public var swapUsedBytes: UInt64
    /// Pages swapped out since boot. Rising means the Mac is swapping right now.
    public var swapOuts: UInt64

    public init(time: Date, pressure: PressureLevel, freePercent: Int, physicalBytes: UInt64,
                usedBytes: UInt64, swapUsedBytes: UInt64, swapOuts: UInt64) {
        self.time = time
        self.pressure = pressure
        self.freePercent = freePercent
        self.physicalBytes = physicalBytes
        self.usedBytes = usedBytes
        self.swapUsedBytes = swapUsedBytes
        self.swapOuts = swapOuts
    }
}

/// Where readings come from. The system reader in the app; a fake in tests.
public protocol MemoryReadingSource: Sendable {
    func read() -> MemoryReading
}
