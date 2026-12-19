// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Settings",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Settings", targets: ["SettingsViewModels"])
    ],
    dependencies: [
        .package(path: "../../Domain")
    ],
    targets: [
        .target(name: "SettingsViewModels", dependencies: [.product(name: "Domain", package: "Domain")]),
        .testTarget(
            name: "SettingsViewModelsTests",
            dependencies: ["SettingsViewModels", .product(name: "DomainTestDoubles", package: "Domain")]
        ),
    ]
)
