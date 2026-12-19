// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Onboarding",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Onboarding", targets: ["OnboardingViewModels"])
    ],
    dependencies: [
        .package(path: "../../Domain")
    ],
    targets: [
        .target(name: "OnboardingViewModels", dependencies: [.product(name: "Domain", package: "Domain")]),
        .testTarget(
            name: "OnboardingViewModelsTests",
            dependencies: ["OnboardingViewModels", .product(name: "DomainTestDoubles", package: "Domain")]
        ),
    ]
)
