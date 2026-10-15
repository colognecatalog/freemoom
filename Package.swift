// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "freemoom",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "freemoom", path: "Sources/freemoom")
    ]
)
