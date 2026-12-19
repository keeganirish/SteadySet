// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Backup",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Backup", targets: ["Backup"])
    ],
    dependencies: [
        .package(path: "../../Domain")
    ],
    targets: [
        .target(name: "Backup", dependencies: ["Domain"]),
        .testTarget(
            name: "BackupTests",
            dependencies: ["Backup", .product(name: "DomainTestDoubles", package: "Domain")]
        ),
    ]
)
