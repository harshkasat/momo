/// A small grid of colour codes. Each character names one colour in `CatPalette`; "." is empty.
public struct PixelGrid: Equatable, Sendable {
    public let width: Int
    public let height: Int
    public private(set) var cells: [[Character]]

    public static let empty: Character = "."

    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
        cells = Array(repeating: Array(repeating: Self.empty, count: width), count: height)
    }

    public subscript(x: Int, y: Int) -> Character {
        get { cells[y][x] }
        set { cells[y][x] = newValue }
    }

    /// Paints a sprite with its top-left corner at (ox, oy). Empty cells in the sprite leave the grid as it was.
    public mutating func put(_ rows: [String], x ox: Int, y oy: Int) {
        for (j, row) in rows.enumerated() {
            let y = oy + j
            guard y >= 0, y < height else { continue }
            for (i, ch) in row.enumerated() where ch != Self.empty {
                let x = ox + i
                if x >= 0, x < width { cells[y][x] = ch }
            }
        }
    }

    /// Sets single cells, skipping any outside the grid.
    public mutating func dots(_ points: [(Int, Int, Character)]) {
        for (x, y, ch) in points where x >= 0 && x < width && y >= 0 && y < height {
            cells[y][x] = ch
        }
    }
}
