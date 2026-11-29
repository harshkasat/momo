import Foundation
import Testing
@testable import MomoCore

private let gb: UInt64 = 1 << 30

private func reading(free: Int, swapGB: Double, pressure: PressureLevel = .normal,
                     swapOuts: UInt64 = 0, at seconds: TimeInterval = 0) -> MemoryReading {
    MemoryReading(time: Date(timeIntervalSince1970: seconds), pressure: pressure, freePercent: free,
                  physicalBytes: 16 * gb, usedBytes: 0, swapUsedBytes: UInt64(swapGB * Double(gb)),
                  swapOuts: swapOuts)
}

struct HealthPolicyTests {
    let policy = HealthPolicy()

    /// The four points measured on this Mac on 2026-11-23 to 11-29.
    @Test func calibrationPoints() {
        #expect(policy.mood(for: reading(free: 32, swapGB: 14.5), swapping: false) == .angry)
        #expect(policy.mood(for: reading(free: 40, swapGB: 5), swapping: false) == .sigh)
        #expect(policy.mood(for: reading(free: 77, swapGB: 0.5), swapping: false) == .happy)
        // Swap stays high after recovery; it must not keep Momo sighing.
        #expect(policy.mood(for: reading(free: 61, swapGB: 5), swapping: false) == .happy)
    }

    @Test func kernelLevelWins() {
        #expect(policy.mood(for: reading(free: 80, swapGB: 0, pressure: .warn), swapping: false) == .sigh)
        #expect(policy.mood(for: reading(free: 80, swapGB: 0, pressure: .critical), swapping: false) == .angry)
    }

    @Test func activeSwappingSighs() {
        #expect(policy.mood(for: reading(free: 70, swapGB: 1), swapping: true) == .sigh)
    }
}

struct MoodMachineTests {
    @Test func worsensOnlyAfterTwoReadings() {
        let machine = MoodMachine()
        #expect(machine.feed(reading(free: 20, swapGB: 0, at: 0)) == .happy)
        #expect(machine.feed(reading(free: 20, swapGB: 0, at: 5)) == .angry)
    }

    @Test func criticalLandsAtOnce() {
        let machine = MoodMachine()
        #expect(machine.feed(reading(free: 80, swapGB: 0, pressure: .critical)) == .angry)
    }

    @Test func improvesOnlyAfterAMinuteClearlyBetter() {
        let machine = MoodMachine()
        machine.feed(reading(free: 20, swapGB: 0, at: 0))
        machine.feed(reading(free: 20, swapGB: 0, at: 5))
        #expect(machine.mood == .angry)
        // 31% is past the angry line but inside the 5-point margin: stays angry however long it lasts.
        #expect(machine.feed(reading(free: 31, swapGB: 0, at: 10)) == .angry)
        #expect(machine.feed(reading(free: 31, swapGB: 0, at: 100)) == .angry)
        // Clearly better, but for less than a minute.
        #expect(machine.feed(reading(free: 80, swapGB: 0, at: 105)) == .angry)
        #expect(machine.feed(reading(free: 80, swapGB: 0, at: 150)) == .angry)
        #expect(machine.feed(reading(free: 80, swapGB: 0, at: 165)) == .happy)
    }

    @Test func risingSwapOutsSigh() {
        let machine = MoodMachine()
        for (i, outs) in [UInt64(10), 20, 30, 40].enumerated() {
            machine.feed(reading(free: 70, swapGB: 1, swapOuts: outs, at: Double(i) * 5))
        }
        #expect(machine.mood == .sigh)
    }
}
