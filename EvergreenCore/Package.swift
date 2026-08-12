// swift-tools-version:5.10
import PackageDescription

// Pure-Foundation domain logic, deliberately free of SwiftUI/SwiftData so it can be
// unit-tested on any platform (including Linux CI) without an iOS SDK.
let package = Package(
    name: "EvergreenCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "EvergreenCore", targets: ["EvergreenCore"]),
    ],
    targets: [
        .target(name: "EvergreenCore"),
        .testTarget(name: "EvergreenCoreTests", dependencies: ["EvergreenCore"]),
    ]
)
