// swift-tools-version: 6.0
import PackageDescription

// FlipperKit — Flipper Zero BLE transport + protobuf RPC client.
// Vendored from https://github.com/flipper-hero/ios-app (MIT, see LICENSE).
// Only the transport/protocol layer is used; none of FlipperHero's agent or UI code.
let package = Package(
    name: "FlipperKit",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "FlipperKit", targets: ["FlipperKit"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-protobuf.git", from: "1.38.1"),
    ],
    targets: [
        .target(
            name: "FlipperProto",
            dependencies: [.product(name: "SwiftProtobuf", package: "swift-protobuf")]
        ),
        .target(
            name: "FlipperKit",
            dependencies: ["FlipperProto"],
            resources: [.process("Resources")]
        ),
    ],
    swiftLanguageModes: [.v5]
)
