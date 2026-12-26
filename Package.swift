// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BarPin",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "BarPinCore"),
        .executableTarget(name: "BarPin", dependencies: ["BarPinCore"]),
        .executableTarget(name: "RuleChecks", dependencies: ["BarPinCore"], path: "Tests")
    ]
)
