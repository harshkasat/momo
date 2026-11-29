/// Turns one reading into the mood it deserves. The mood is the worst of three rules.
/// Every threshold is a percent of RAM or a kernel level, so it fits Macs of any size.
/// Calibrated on one 16 GB Mac (2026-11): stuck at 32% free with 14.5 GB swap, usable at 40% with 5 GB,
/// good at 75-80% with under 1 GB.
public struct HealthPolicy: Sendable {
    /// Free percent at or above this is happy.
    public var happyFreePercent = 45
    /// Free percent below this is angry.
    public var angryFreePercent = 30
    /// Swap above this share of RAM is angry, but only while free memory is also under `swapAngryFreePercent`.
    /// Swap alone is sticky: it stays high long after the Mac has recovered.
    public var swapAngryShareOfRAM = 0.5
    public var swapAngryFreePercent = 40

    public init() {}

    /// - Parameters:
    ///   - swapping: swap-outs rose across the last samples, so the Mac is swapping right now.
    ///   - margin: extra free percent demanded before calling things better (hysteresis when improving).
    public func mood(for r: MemoryReading, swapping: Bool, margin: Int = 0) -> Mood {
        let kernel: Mood = switch r.pressure {
        case .normal: .happy
        case .warn: .sigh
        case .critical: .angry
        }

        let free: Mood
        if r.freePercent < angryFreePercent + margin {
            free = .angry
        } else if r.freePercent < happyFreePercent + margin {
            free = .sigh
        } else {
            free = .happy
        }

        let swapLimit = Double(r.physicalBytes) * swapAngryShareOfRAM
        let swap: Mood
        if Double(r.swapUsedBytes) > swapLimit && r.freePercent < swapAngryFreePercent + margin {
            swap = .angry
        } else if swapping {
            swap = .sigh
        } else {
            swap = .happy
        }

        return Mood.worst(kernel, free, swap)
    }
}
