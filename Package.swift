// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "ScreenControl",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "DisplayKernel", targets: ["DisplayKernel"]),
        .library(name: "DisplayPower", targets: ["DisplayPower"]),
    ],
    targets: [
        .target(name: "DisplayKernel"),
        .target(name: "DisplayPower", dependencies: ["DisplayKernel"]),
        .testTarget(name: "DisplayPowerTests", dependencies: ["DisplayPower", "DisplayKernel"]),
    ],
    swiftLanguageModes: [.v6]
)
