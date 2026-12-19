// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Settings",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Settings", targets: ["Settings", "SettingsViewModels"])
    ],
    dependencies: [
        .package(path: "../../Domain"),
        .package(path: "../../DesignSystem"),
    ],
    targets: [
        .target(name: "SettingsViewModels", dependencies: [.product(name: "Domain", package: "Domain")]),
        .target(
            name: "Settings",
            dependencies: [
                "SettingsViewModels",
                .product(name: "Domain", package: "Domain"),
                .product(name: "DesignSystem", package: "DesignSystem"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "SettingsViewModelsTests",
            dependencies: ["SettingsViewModels", .product(name: "DomainTestDoubles", package: "Domain")]
        ),
    ]
)
