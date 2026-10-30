// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "VozTypeDictation",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/Desert-Ant-Labs/desert-ant-core.git", from: "4.2.2")
    ],
    targets: [
        // Core library — all logic, importable by tests
        .target(
            name: "VozTypeDictationCore",
            dependencies: [
                .product(name: "Voz", package: "desert-ant-core")
            ],
            path: "Sources/VozTypeDictationCore"
        ),
        // App entry point
        .executableTarget(
            name: "VozTypeDictation",
            dependencies: ["VozTypeDictationCore"],
            path: "Sources/VozTypeDictation",
            exclude: ["Info.plist"]
        ),
        // Test runner
        .executableTarget(
            name: "VozTypeDictationTests",
            dependencies: ["VozTypeDictationCore"],
            path: "Tests/VozTypeDictationTests"
        )
    ]
)
