// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MagicIsland",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "MagicIsland", targets: ["MagicIsland"]),
        .executable(name: "island", targets: ["IslandCommandLine"]),
    ],
    targets: [
        .target(name: "IslandCore"),
        .executableTarget(name: "MagicIsland", dependencies: ["IslandCore"]),
        .executableTarget(name: "IslandCommandLine", dependencies: ["IslandCore"]),
        .testTarget(name: "IslandCoreTests", dependencies: ["IslandCore"]),
    ],
    swiftLanguageModes: [.v5]
)
