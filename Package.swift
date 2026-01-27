// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "VibeCaffeine",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "VibeCaffeine",
            path: "Sources/VibeCaffeine",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("AppKit")
            ]
        ),
        .testTarget(
            name: "VibeCaffeineTests",
            dependencies: ["VibeCaffeine"],
            path: "Tests/VibeCaffeineTests"
        )
    ]
)
