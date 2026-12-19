// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BlackRussiaIOS",
    platforms: [.iOS(.v15), .macOS(.v12)],
    products: [
        .library(name: "BlackRussiaCore", targets: ["BlackRussiaCore"])
    ],
    targets: [
        .target(
            name: "BlackRussiaCore",
            path: "Sources/BlackRussiaCore",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "BlackRussiaCoreTests",
            dependencies: ["BlackRussiaCore"],
            path: "Tests/BlackRussiaCoreTests"
        )
    ]
)
