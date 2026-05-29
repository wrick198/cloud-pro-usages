// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ClaudeProWidget",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "ClaudeProWidget",
            path: "Sources/ClaudeProWidget"
        )
    ]
)
