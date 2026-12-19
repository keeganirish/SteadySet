// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Dashboard",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Dashboard", targets: ["Dashboard", "DashboardViewModels"])
    ],
    dependencies: [
        .package(path: "../../Domain"),
        .package(path: "../../DesignSystem"),
    ],
    targets: [
        .target(name: "DashboardViewModels", dependencies: [.product(name: "Domain", package: "Domain")]),
        .target(
            name: "Dashboard",
            dependencies: [
                "DashboardViewModels",
                .product(name: "Domain", package: "Domain"),
                .product(name: "DesignSystem", package: "DesignSystem"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "DashboardViewModelsTests",
            dependencies: ["DashboardViewModels", .product(name: "DomainTestDoubles", package: "Domain")]
        ),
    ]
)
