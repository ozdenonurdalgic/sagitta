// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Yazi",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Yazi", path: "Sources/Yazi")
    ]
)
