// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SleevePriceKit",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "SleevePriceKit", targets: ["SleevePriceKit"])
    ],
    targets: [
        .target(name: "SleevePriceKit"),
        .testTarget(
            name: "SleevePriceKitTests",
            dependencies: ["SleevePriceKit"],
            resources: [.copy("Fixtures")]
        )
    ]
)
