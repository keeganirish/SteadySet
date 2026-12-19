// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Health",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Health", targets: ["Health"])
    ],
    dependencies: [
        .package(path: "../../Domain")
    ],
    targets: [
        .target(name: "Health", dependencies: ["Domain"]),
        .testTarget(name: "HealthTests", dependencies: ["Health"]),
    ]
)
