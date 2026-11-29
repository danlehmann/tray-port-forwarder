// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "PortForwarder",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "PortForwarder",
            swiftSettings: [.unsafeFlags(["-parse-as-library"])]
        ),
        .testTarget(
            name: "PortForwarderTests",
            dependencies: ["PortForwarder"]
        )
    ]
)
