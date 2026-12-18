// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Logging",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Logging", targets: ["LoggingViewModels"])
    ],
    dependencies: [
        .package(path: "../../Domain")
    ],
    targets: [
        .target(name: "LoggingViewModels", dependencies: [.product(name: "Domain", package: "Domain")]),
        .testTarget(
            name: "LoggingViewModelsTests",
            dependencies: ["LoggingViewModels", .product(name: "DomainTestDoubles", package: "Domain")]
        ),
    ]
)
