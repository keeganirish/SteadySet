// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Places",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Places", targets: ["Places", "PlacesViewModels"])
    ],
    dependencies: [
        .package(path: "../../Domain"),
        .package(path: "../../DesignSystem"),
    ],
    targets: [
        .target(name: "PlacesViewModels", dependencies: [.product(name: "Domain", package: "Domain")]),
        .target(
            name: "Places",
            dependencies: [
                "PlacesViewModels",
                .product(name: "Domain", package: "Domain"),
                .product(name: "DesignSystem", package: "DesignSystem"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "PlacesViewModelsTests",
            dependencies: ["PlacesViewModels", .product(name: "DomainTestDoubles", package: "Domain")]
        ),
    ]
)
