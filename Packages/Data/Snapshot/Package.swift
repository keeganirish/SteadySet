// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Snapshot",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Snapshot", targets: ["Snapshot"])
    ],
    dependencies: [
        .package(path: "../../Domain")
    ],
    targets: [
        .target(name: "Snapshot", dependencies: ["Domain"]),
        .testTarget(name: "SnapshotTests", dependencies: ["Snapshot"]),
    ]
)
