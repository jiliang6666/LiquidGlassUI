// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LiquidGlassUI",
    defaultLocalization: "zh-Hans",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
    ],
    products: [
        .library(name: "LiquidGlassCore", targets: ["LiquidGlassCore"]),
        .library(name: "LiquidGlassUI", targets: ["LiquidGlassUI"]),
        .library(name: "LiquidGlassSettings", targets: ["LiquidGlassSettings"]),
        .executable(name: "lg-export-tokens", targets: ["LGExportTokens"]),
        .executable(name: "LiquidGlassGallery", targets: ["LiquidGlassGallery"]),
    ],
    targets: [
        .target(
            name: "LiquidGlassCore",
            path: "Sources/LiquidGlassCore"
        ),
        .target(
            name: "LiquidGlassUI",
            dependencies: ["LiquidGlassCore"],
            path: "Sources/LiquidGlassUI",
            resources: [.process("Resources")]
        ),
        .target(
            name: "LiquidGlassSettings",
            dependencies: ["LiquidGlassCore", "LiquidGlassUI"],
            path: "Sources/LiquidGlassSettings"
        ),
        .executableTarget(
            name: "LGExportTokens",
            dependencies: ["LiquidGlassCore"],
            path: "Sources/LGExportTokens"
        ),
        .executableTarget(
            name: "LiquidGlassGallery",
            dependencies: ["LiquidGlassCore", "LiquidGlassUI", "LiquidGlassSettings"],
            path: "Examples/LiquidGlassGallery"
        ),
        .testTarget(
            name: "LiquidGlassCoreTests",
            dependencies: ["LiquidGlassCore"],
            path: "Tests/LiquidGlassCoreTests"
        ),
        .testTarget(
            name: "LiquidGlassUITests",
            dependencies: ["LiquidGlassCore", "LiquidGlassUI", "LiquidGlassSettings"],
            path: "Tests/LiquidGlassUITests"
        ),
    ]
)
