// swift-tools-version: 6.0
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
    dependencies: [
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing", from: "1.17.6")
    ],
    targets: [
        .target(
            name: "AudioSnapshotTesting",
            dependencies: [
                .product(name: "SnapshotTesting", package: "swift-snapshot-testing")
            ]
        ),
        .testTarget(
            name: "AudioSnapshotTestingTests",
            dependencies: ["AudioSnapshotTesting"],
            resources: [.process("Resources")]
        )
    ]
)
