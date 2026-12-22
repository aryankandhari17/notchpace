// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Notchpace",
    platforms: [.macOS("14.2")],
    targets: [
        .target(name: "PaceCore"),
        .executableTarget(name: "Notchpace", dependencies: ["PaceCore"]),
        .executableTarget(name: "pacecheck", dependencies: ["PaceCore"]),
    ]
)
