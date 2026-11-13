// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Yazi",
    platforms: [.macOS(.v14)],
    targets: [
        // FoundationModels macOS 26+; eski sürümlerde açılabilsin diye zayıf bağlanır.
        .executableTarget(name: "Yazi", path: "Sources/Yazi",
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-weak_framework", "-Xlinker", "FoundationModels"])])
    ]
)
