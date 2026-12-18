// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Dashboard",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Dashboard", targets: ["DashboardViewModels"])
    ],
    dependencies: [
        .package(path: "../../Domain")
    ],
    targets: [
        .target(name: "DashboardViewModels", dependencies: [.product(name: "Domain", package: "Domain")]),
        .testTarget(
            name: "DashboardViewModelsTests",
            dependencies: ["DashboardViewModels", .product(name: "DomainTestDoubles", package: "Domain")]
        ),
    ]
)
