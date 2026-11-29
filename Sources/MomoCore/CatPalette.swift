/// Colours for each cell code, as 0xRRGGBB. Copied from the design canvas.
/// "1", "2" and "L" change with the mood: teal when calm, amber when tight, red when angry.
public struct CatPalette: Sendable {
    public let accent: UInt32

    public init(accent: UInt32 = 0x1FB5A3) {
        self.accent = accent
    }

    private static let fixed: [Character: UInt32] = [
        "F": 0xFFFFFF, "K": 0x1B1B1F, "W": 0xFFFFFF, "C": 0xF3EAD9, "G": 0xCDBFAE,
        "P": 0xF4A6B0, "e": 0xC98D58, "D": 0xA86F3E, "d": 0x7C4F2B, "M": 0x343741,
        "m": 0x16181D, "h": 0x4A4E5A, "o": 0xF08A3C, "B": 0x4B4F5A, "b": 0x747987,
        "R": 0xD9423A, "r": 0xA92F29, "q": 0xF08078, "S": 0xB9C4D4, "A": 0xE2463A,
    ]

    /// Returns nil for an empty cell.
    public func rgb(for code: Character, mood: Mood) -> UInt32? {
        switch code {
        case "1": switch mood { case .angry: 0xFF5A4D; case .sigh: 0xFFB238; case .happy: accent }
        case "2": switch mood { case .angry: 0xFFE1DD; case .sigh: 0xFFE0A3; case .happy: 0x8BE36A }
        case "L": switch mood { case .angry: 0xE2463A; case .sigh: 0xF0A020; case .happy: accent }
        default: Self.fixed[code]
        }
    }
}
