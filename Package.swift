// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Akahu",
    platforms: [
        .iOS(.v15),
        .macOS(.v12),
        .tvOS(.v15),
        .watchOS(.v8),
    ],
    products: [
        .library(name: "Akahu", targets: ["Akahu"]),
    ],
    targets: [
        .target(
            name: "Akahu",
            path: "Sources/Akahu"
        ),
        .testTarget(
            name: "AkahuTests",
            dependencies: ["Akahu"],
            path: "Tests/AkahuTests",
            resources: [
                .copy("Fixtures"),
            ]
        ),
    ]
)
