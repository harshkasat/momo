/// How Momo feels about the Mac's memory right now.
public enum Mood: String, CaseIterable, Sendable {
    case happy
    case sigh
    case angry

    /// Higher is worse. Used to pick the worst of several signals and to tell worsening from improving.
    public var severity: Int {
        switch self {
        case .happy: 0
        case .sigh: 1
        case .angry: 2
        }
    }

    public static func worst(_ moods: Mood...) -> Mood {
        moods.max { $0.severity < $1.severity } ?? .happy
    }

    /// The next mood in the cycle; used by the debug override.
    public var next: Mood {
        switch self {
        case .happy: .sigh
        case .sigh: .angry
        case .angry: .happy
        }
    }

    /// One plain sentence for the popover and accessibility.
    public var statusLine: String {
        switch self {
        case .happy: "All good"
        case .sigh: "Getting tight"
        case .angry: "Time to free some memory"
        }
    }
}
