// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "IOSComponents",
    defaultLocalization: "en",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "DesignKit", targets: ["DesignKit"]),
        .library(name: "ComponentKit", targets: ["ComponentKit"]),
        .library(name: "GestureKit", targets: ["GestureKit"]),
        .library(name: "LocalizationKit", targets: ["LocalizationKit"]),
        .library(name: "TestKit", targets: ["TestKit"]),
        .library(name: "UITestKit", targets: ["UITestKit"]),
    ],
    targets: [
        .target(name: "DesignKit"),
        .target(name: "LocalizationKit", dependencies: ["DesignKit"], resources: [.process("Resources")]),
        .target(name: "ComponentKit", dependencies: ["DesignKit", "LocalizationKit"], resources: [.process("Resources")]),
        .target(name: "GestureKit", dependencies: ["DesignKit"], resources: [.process("Resources")]),
        .target(name: "TestKit", dependencies: ["DesignKit"]),
        .target(name: "UITestKit"),
        .testTarget(name: "DesignKitTests", dependencies: ["DesignKit"]),
        .testTarget(name: "LocalizationKitTests", dependencies: ["LocalizationKit"]),
        .testTarget(name: "ComponentKitTests", dependencies: ["ComponentKit", "DesignKit"]),
        .testTarget(name: "GestureKitTests", dependencies: ["GestureKit", "DesignKit"]),
        .testTarget(name: "TestKitTests", dependencies: ["TestKit", "DesignKit"]),
        .testTarget(name: "UITestKitTests", dependencies: ["UITestKit"]),
    ]
)
