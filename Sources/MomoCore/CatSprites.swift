/// The pixel drawings of Momo, copied from the approved design canvas (Cat board).
/// The scene is 44 x 28 cells; the menu bar desk (option A) is 28 x 14.
enum CatSprites {
    private static func rep(_ ch: Character, _ n: Int) -> String { String(repeating: ch, count: n) }

    static let desk = [
        "." + rep("K", 40) + ".",
        "K" + rep("e", 40) + "K",
        "K" + rep("D", 40) + "K",
        "K" + rep("d", 40) + "K",
        "." + rep("K", 40) + ".",
    ]

    static let monitor = [
        ".KKKKKKKKKKK.",
        "KMMMMMMMMMMMK",
        "KMmmmmmmmmmMK",
        "KMmmmmmmmmmMK",
        "KMmmmmmmmmmMK",
        "KMmmmmmmmmmMK",
        "KMmmmmmmmmmMK",
        "KMmmmmmmmmmMK",
        "KMmmmmmmmmmMK",
        "KMMMMMMMMMoMK",
        "KMMMMMMMMMMMK",
        ".KKKKKKKKKKK.",
    ]

    static let stand = [
        "..KhK..",
        "..KhK..",
        "KhhhhhK",
    ]

    static let keyboard = [
        ".KKKKKKKKKKK.",
        "KbBbBbBbBbBbK",
        "KBBBBBBBBBBBK",
    ]

    static let mug = [
        ".KKKK...",
        "KqRRrKK.",
        "KqRRrK.K",
        "KRRRrK.K",
        "KRRRrKK.",
        ".KKKK...",
    ]

    static let tail = [
        ".KKK.",
        "KGGGK",
        "KGGWK",
        "KGWWK",
        ".KWWK",
        ".KWWK",
        ".KWWK",
        ".KWWK",
    ]

    static let tailPuff = [
        ".K.K.K.",
        "KGKGKGK",
        "KGGGGGK",
        "KGGWGGK",
        "KGWWWGK",
        ".KWWWK.",
        ".KWWWK.",
        ".KWWWK.",
        ".KWWWK.",
    ]

    static let body = [
        "...KKKKKKKKK...",
        "..KWWWWWWWGGK..",
        ".KWWWWWWWWCGGK.",
        ".KWWWWWWWWWCGK.",
        "KWWWWWWWWWWWCGK",
        "KWWWWWWWWWWWWCK",
        "KWWWWWWWWWWWWWK",
        "KWWWWWWWWWWWWWK",
        "KWWWWWWWWWWWWWK",
    ]

    static let head: [Mood: [String]] = [
        .happy: [
            ".KK.........KK.",
            "KPWK.......KGPK",
            "KPPWK.....KGPPK",
            "KPPWWKKKKKGGPPK",
            "KWWWWWWWCGGGGGK",
            "KWWWWWWWCGGGGGK",
            "KWWKWWWWCCGKGGK",
            "KWWKWWWWWCCKCCK",
            "KWWWWWWKWWWCCCK",
            "KWWWWWKWKWWWWCK",
            ".KWWWWWWWWWWWK.",
            "..KKWWWWWWWKK..",
            "....KKKKKKK....",
        ],
        .sigh: [
            "...............",
            ".KK.........KK.",
            "KPWKK.....KKGPK",
            "KPPWWKKKKKGGPPK",
            "KWWWWWWWCGGGGGK",
            "KWWWWWWWCGGGGGK",
            "KWWWWWWWCCGGGGK",
            "KWKKWWWWWCCKKCK",
            "KWWWWWWKWWWCCCK",
            "KWWWWWKKKWWWWCK",
            ".KWWWWWWWWWWWK.",
            "..KKWWWWWWWKK..",
            "....KKKKKKK....",
        ],
        .angry: [
            "...............",
            "KK...........KK",
            "KPKK.......KKPK",
            "KPPWKKKKKKKGPPK",
            "KWWWWWWWCGGGGGK",
            "KWKWWWWWCGGGKGK",
            "KWWKKWWWCCKKGGK",
            "KWWKWWWWWCCKCCK",
            "KWWWWWWKWWWCCCK",
            "KWWWWWKKKWWWWCK",
            ".KWWWKWWWKWWWK.",
            "..KKWWWWWWWKK..",
            "....KKKKKKK....",
        ],
    ]

    static let paw = [
        ".KKK.",
        "KWWWK",
        "KWWWK",
        ".KKK.",
    ]

    /// Two frames per mood for the big monitor.
    static let screen: [Mood: [[String]]] = [
        .happy: [
            [".........", ".11.2.11.", ".........", ".2.111...", ".........", ".11.22...", "........."],
            [".........", ".11.2.11.", ".........", ".2.111...", ".........", ".11.22.1.", "........."],
        ],
        .sigh: [
            [".........", ".11.2....", ".........", ".1.......", ".........", ".........", "........."],
            [".........", ".11.2....", ".........", ".........", ".........", ".........", "........."],
        ],
        .angry: [
            ["111111111", "1.......1", "1...2...1", "1...2...1", "1.......1", "1...2...1", "111111111"],
            ["111111111", "111111111", "1111m1111", "1111m1111", "111111111", "1111m1111", "111111111"],
        ],
    ]

    /// The head alone, 16 x 11; option A puts it behind the tiny keyboard.
    static let glyph: [Mood: [String]] = [
        .happy: [
            ".KK..........KK.",
            "KPPK........KPPK",
            "KPPWKKKKKKKKGPPK",
            "KWWWWWWWWWCGGGGK",
            "KWWWWWWWWWWCGGGK",
            "KWWKWWWWWWWWKGGK",
            "KWWKWWWWWWWWKWGK",
            "KWWWWWWKKWWWWWWK",
            "KWWWWWWWWWWWWWWK",
            ".KWWWWWWWWWWWWK.",
            "..KKKKKKKKKKKK..",
        ],
        .sigh: [
            "................",
            ".KK..........KK.",
            "KPPKKKKKKKKKKPPK",
            "KWWWWWWWWWCGGGGK",
            "KWWWWWWWWWWCGGGK",
            "KWWWWWWWWWWWWGGK",
            "KWKKWWWWWWWWKKGK",
            "KWWWWWWKKWWWWWWK",
            "KWWWWWWWWWWWWWWK",
            ".KWWWWWWWWWWWWK.",
            "..KKKKKKKKKKKK..",
        ],
        .angry: [
            "................",
            "KK............KK",
            "KPKKKKKKKKKKKKPK",
            "KWWWWWWWWWCGGGGK",
            "KWKWWWWWWWWCGKGK",
            "KWWKKWWWWWWKKGGK",
            "KWWKWWWWWWWWKWGK",
            "KWWWWWWKKWWWWWWK",
            "KWWWWWKWWKWWWWWK",
            ".KWWWWWWWWWWWWK.",
            "..KKKKKKKKKKKK..",
        ],
    ]

    static let miniMonitor = [
        ".KKKKKKK.",
        "KMMMMMMMK",
        "KMmmmmmMK",
        "KMmmmmmMK",
        "KMmmmmmMK",
        "KMmmmmmMK",
        "KMMMMMMMK",
        ".KKKKKKK.",
    ]

    /// Two frames per mood for the tiny menu bar monitor.
    static let miniScreen: [Mood: [[String]]] = [
        .happy: [["LL.L.", ".....", "L.LL.", "....."], ["LL.LL", ".....", "L.LL.", ".L..."]],
        .sigh: [["LL...", ".....", "L....", "....."], ["LL...", ".....", ".....", "....."]],
        .angry: [["LLLLL", "LL.LL", "LL.LL", "LLLLL"], ["LLLLL", "LLLLL", "LLLLL", "LLLLL"]],
    ]

    static let miniStand = ["..K..", "..K..", "KKKKK"]
    static let miniKeys = [".BBBBBBBBBBBBBB."]
    static let miniDesk = [rep("D", 28)]
}
