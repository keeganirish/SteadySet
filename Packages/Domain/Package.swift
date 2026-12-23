// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Domain",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Domain", targets: ["Domain"]),
        .library(name: "DomainTestDoubles", targets: ["DomainTestDoubles"]),
    ],
    targets: [
        .target(name: "Domain"),
        .target(name: "DomainTestDoubles", dependencies: ["Domain"]),
        .testTarget(name: "DomainTests", dependencies: ["Domain", "DomainTestDoubles"]),
    ]
)
