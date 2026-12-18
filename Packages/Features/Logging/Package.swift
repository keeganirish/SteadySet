// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Logging",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Logging", targets: ["Logging", "LoggingViewModels"])
    ],
    dependencies: [
        .package(path: "../../Domain"),
        .package(path: "../../DesignSystem"),
    ],
    targets: [
        .target(name: "LoggingViewModels", dependencies: [.product(name: "Domain", package: "Domain")]),
        .target(
            name: "Logging",
            dependencies: [
                "LoggingViewModels",
                .product(name: "Domain", package: "Domain"),
                .product(name: "DesignSystem", package: "DesignSystem"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "LoggingViewModelsTests",
            dependencies: ["LoggingViewModels", .product(name: "DomainTestDoubles", package: "Domain")]
        ),
    ]
)
