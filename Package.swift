// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Secondary",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "Secondary", dependencies: ["Shared"]),
        .executableTarget(name: "Launcher", dependencies: ["Shared"]),
        .target(name: "Shared"),
        .testTarget(name: "SecondaryTests", dependencies: ["Secondary", "Shared"]),
    ]
)
