// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MagicTap",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "MagicTapCore", targets: ["MagicTapCore"]),
        .executable(name: "MagicTap", targets: ["MagicTap"])
    ],
    targets: [
        .target(
            name: "CMultitouchBridge",
            path: "Sources/CMultitouchBridge",
            publicHeadersPath: "include"
        ),
        .target(
            name: "MagicTapCore",
            path: "Sources/MagicTapCore"
        ),
        .executableTarget(
            name: "MagicTap",
            dependencies: ["CMultitouchBridge", "MagicTapCore"],
            path: "Sources/MagicTap",
            linkerSettings: [
                .linkedFramework("Cocoa"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("Charts"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("IOKit"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .testTarget(
            name: "MagicTapCoreTests",
            dependencies: ["MagicTapCore"],
            path: "Tests/MagicTapCoreTests"
        )
    ]
)
