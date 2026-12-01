// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CapgoCapacitorWidgetKit",
    platforms: [.iOS(.v16)],
    products: [
        .library(
            name: "CapgoCapacitorWidgetKit",
            targets: ["CapgoWidgetKitPlugin"]
        ),
        .library(
            name: "CapgoWidgetKitShared",
            targets: ["CapgoWidgetKitShared"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor.git", from: "9.0.0"),
        .package(url: "https://github.com/swhitty/SwiftDraw.git", .upToNextMinor(from: "0.29.0"))
    ],
    targets: [
        .target(
            name: "CapgoWidgetKitShared",
            dependencies: [
                .product(name: "SwiftDraw", package: "SwiftDraw")
            ],
            path: "ios/Sources/CapgoWidgetKitPlugin",
            exclude: ["CapgoWidgetKitPlugin.swift"]
        ),
        .target(
            name: "CapgoWidgetKitPlugin",
            dependencies: [
                "CapgoWidgetKitShared",
                .product(name: "Capacitor", package: "capacitor")
            ],
            path: "ios/Sources/CapgoWidgetKitPlugin",
            sources: ["CapgoWidgetKitPlugin.swift"]
        ),
        .testTarget(
            name: "CapgoWidgetKitPluginTests",
            dependencies: ["CapgoWidgetKitShared"],
            path: "ios/Tests/CapgoWidgetKitPluginTests"
        )
    ]
)
