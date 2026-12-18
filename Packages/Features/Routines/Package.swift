// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Routines",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Routines", targets: ["RoutinesViewModels"])
    ],
    dependencies: [
        .package(path: "../../Domain")
    ],
    targets: [
        .target(name: "RoutinesViewModels", dependencies: [.product(name: "Domain", package: "Domain")]),
        .testTarget(
            name: "RoutinesViewModelsTests",
            dependencies: ["RoutinesViewModels", .product(name: "DomainTestDoubles", package: "Domain")]
        ),
    ]
)
