// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "CodexACM",
    platforms: [
        .macOS(.v15)
    ],
    targets: [
        .executableTarget(
            name: "CodexACM",
            path: "Sources/CodexACM",
            exclude: ["Resources/Info.plist"]
        )
    ]
)
