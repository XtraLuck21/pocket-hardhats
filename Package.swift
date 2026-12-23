// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PocketHardhats",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "PocketHardhats", linkerSettings: [.linkedLibrary("sqlite3")]),
        .testTarget(name: "PocketHardhatsTests", dependencies: ["PocketHardhats"])
    ]
)
