// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "AudioSnapshotTesting",
    platforms: [.iOS(.v15), .macOS(.v12), .tvOS(.v13), .watchOS(.v6)],
    products: [
        .library(
            name: "AudioSnapshotTesting",
            targets: ["AudioSnapshotTesting"]
        )
    ],
    targets: [
        .target(
            name: "AudioSnapshotTesting"
        ),
        .testTarget(
            name: "AudioSnapshotTestingTests",
            dependencies: ["AudioSnapshotTesting"],
            resources: [.process("Resources")]
        )
    ]
)
