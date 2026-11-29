import Foundation

/// Holds Momo's mood and keeps it from flickering (State pattern over `Mood`).
/// Worse moods land after `worsenAfterSamples` readings in a row; better moods only after the reading
/// has been better by the policy's margin for `improveAfter` seconds. Kernel-critical pressure lands at once.
public final class MoodMachine {
    public private(set) var mood: Mood = .happy

    private let policy: HealthPolicy
    private let worsenAfterSamples: Int
    private let improveAfter: TimeInterval
    private let improveMargin: Int

    private var worseStreak = 0
    private var betterSince: Date?
    private var recentSwapOuts: [UInt64] = []

    public init(policy: HealthPolicy = HealthPolicy(), worsenAfterSamples: Int = 2,
                improveAfter: TimeInterval = 60, improveMargin: Int = 5) {
        self.policy = policy
        self.worsenAfterSamples = worsenAfterSamples
        self.improveAfter = improveAfter
        self.improveMargin = improveMargin
    }

    /// Feeds one reading and returns the mood to show.
    @discardableResult
    public func feed(_ r: MemoryReading) -> Mood {
        recentSwapOuts.append(r.swapOuts)
        if recentSwapOuts.count > 3 { recentSwapOuts.removeFirst() }
        let swapping = recentSwapOuts.count == 3
            && recentSwapOuts[2] > recentSwapOuts[1] && recentSwapOuts[1] > recentSwapOuts[0]

        if r.pressure == .critical {
            settle(on: .angry)
            return mood
        }

        let target = policy.mood(for: r, swapping: swapping)
        if target.severity > mood.severity {
            betterSince = nil
            worseStreak += 1
            if worseStreak >= worsenAfterSamples { settle(on: target) }
        } else if target.severity < mood.severity {
            worseStreak = 0
            let clearlyBetter = policy.mood(for: r, swapping: swapping, margin: improveMargin)
            if clearlyBetter.severity < mood.severity {
                let since = betterSince ?? r.time
                betterSince = since
                if r.time.timeIntervalSince(since) >= improveAfter { settle(on: clearlyBetter) }
            } else {
                betterSince = nil
            }
        } else {
            worseStreak = 0
            betterSince = nil
        }
        return mood
    }

    private func settle(on newMood: Mood) {
        mood = newMood
        worseStreak = 0
        betterSince = nil
    }
}
