// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Routines",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Routines", targets: ["Routines", "RoutinesViewModels"])
    ],
    dependencies: [
        .package(path: "../../Domain"),
        .package(path: "../../DesignSystem"),
    ],
    targets: [
        .target(name: "RoutinesViewModels", dependencies: [.product(name: "Domain", package: "Domain")]),
        .target(
            name: "Routines",
            dependencies: [
                "RoutinesViewModels",
                .product(name: "Domain", package: "Domain"),
                .product(name: "DesignSystem", package: "DesignSystem"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "RoutinesViewModelsTests",
            dependencies: ["RoutinesViewModels", .product(name: "DomainTestDoubles", package: "Domain")]
        ),
    ]
)
