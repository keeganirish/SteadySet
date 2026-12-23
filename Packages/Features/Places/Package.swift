// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Places",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Places", targets: ["PlacesViewModels"])
    ],
    dependencies: [
        .package(path: "../../Domain")
    ],
    targets: [
        .target(name: "PlacesViewModels", dependencies: [.product(name: "Domain", package: "Domain")]),
        .testTarget(
            name: "PlacesViewModelsTests",
            dependencies: ["PlacesViewModels", .product(name: "DomainTestDoubles", package: "Domain")]
        ),
    ]
)
