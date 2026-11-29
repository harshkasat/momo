// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Momo",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "MomoCore"),
        .executableTarget(name: "Momo", dependencies: ["MomoCore"]),
        .testTarget(name: "MomoCoreTests", dependencies: ["MomoCore"]),
    ]
)
