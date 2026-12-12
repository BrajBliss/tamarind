// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Tamarind",
    platforms: [.macOS("27.0")],
    targets: [
        .executableTarget(
            name: "Tamarind",
            path: "Sources/Tamarind",
            resources: [.copy("Resources/emoji.json")],
            linkerSettings: [.linkedFramework("Carbon")]
        ),
        .testTarget(
            name: "TamarindTests",
            dependencies: ["Tamarind"],
            path: "Tests/TamarindTests"
        ),
    ]
)
