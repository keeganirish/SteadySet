// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Onboarding",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Onboarding", targets: ["Onboarding", "OnboardingViewModels"])
    ],
    dependencies: [
        .package(path: "../../Domain"),
        .package(path: "../../DesignSystem"),
    ],
    targets: [
        .target(name: "OnboardingViewModels", dependencies: [.product(name: "Domain", package: "Domain")]),
        .target(
            name: "Onboarding",
            dependencies: [
                "OnboardingViewModels",
                .product(name: "Domain", package: "Domain"),
                .product(name: "DesignSystem", package: "DesignSystem"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "OnboardingViewModelsTests",
            dependencies: ["OnboardingViewModels", .product(name: "DomainTestDoubles", package: "Domain")]
        ),
    ]
)
