// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "ScreenControl",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "DisplayKernel", targets: ["DisplayKernel"]),
        .library(name: "DisplayPower", targets: ["DisplayPower"]),
        .library(name: "DisplayPowerAdapters", targets: ["DisplayPowerAdapters"]),
        .library(name: "DisplayPowerApp", targets: ["DisplayPowerApp"]),
        .library(name: "SafetyNet", targets: ["SafetyNet"]),
    ],
    targets: [
        .target(name: "DisplayKernel"),
        .target(name: "DisplayPower", dependencies: ["DisplayKernel"]),
        .testTarget(name: "DisplayPowerTests", dependencies: ["DisplayPower", "DisplayKernel"]),
        .target(name: "DisplayPowerAdapters", dependencies: ["DisplayPower", "DisplayKernel"]),
        .testTarget(name: "DisplayPowerAdaptersTests", dependencies: ["DisplayPowerAdapters", "DisplayPower", "DisplayKernel"]),
        .target(name: "DisplayPowerApp", dependencies: ["DisplayPower", "DisplayKernel"]),
        .testTarget(name: "DisplayPowerAppTests", dependencies: ["DisplayPowerApp", "DisplayPower", "DisplayKernel"]),
        .target(name: "SafetyNet"),
        .testTarget(name: "SafetyNetTests", dependencies: ["SafetyNet"]),
        .executableTarget(name: "CatalogAdapterCheck", dependencies: ["DisplayPowerAdapters", "DisplayPower"], path: "checks/catalog-adapter"),
        .executableTarget(name: "PowerSwitchCheck", dependencies: ["DisplayPowerAdapters", "DisplayKernel"], path: "checks/power-switch"),
    ],
    swiftLanguageModes: [.v6]
)
