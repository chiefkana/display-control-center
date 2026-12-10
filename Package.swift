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
        .library(name: "Brightness", targets: ["Brightness"]),
        .library(name: "BrightnessAdapters", targets: ["BrightnessAdapters"]),
        .library(name: "SafetyNet", targets: ["SafetyNet"]),
        .library(name: "SafetyNetAdapters", targets: ["SafetyNetAdapters"]),
    ],
    targets: [
        .target(name: "DisplayKernel"),
        .target(name: "DisplayPower", dependencies: ["DisplayKernel"]),
        .testTarget(name: "DisplayPowerTests", dependencies: ["DisplayPower", "DisplayKernel"]),
        .target(name: "DisplayPowerAdapters", dependencies: ["DisplayPower", "DisplayKernel"]),
        .testTarget(name: "DisplayPowerAdaptersTests", dependencies: ["DisplayPowerAdapters", "DisplayPower", "DisplayKernel"]),
        .target(name: "DisplayPowerApp", dependencies: ["DisplayPower", "DisplayKernel", "Brightness"]),
        .testTarget(name: "DisplayPowerAppTests", dependencies: ["DisplayPowerApp", "DisplayPower", "DisplayKernel", "Brightness"]),
        .target(name: "Brightness", dependencies: ["DisplayKernel"]),
        .testTarget(name: "BrightnessTests", dependencies: ["Brightness", "DisplayKernel"]),
        .target(name: "BrightnessAdapters", dependencies: ["Brightness", "DisplayKernel"]),
        .testTarget(name: "BrightnessAdaptersTests", dependencies: ["BrightnessAdapters", "Brightness", "DisplayKernel"]),
        .target(name: "SafetyNet"),
        .testTarget(name: "SafetyNetTests", dependencies: ["SafetyNet"]),
        .target(name: "SafetyNetAdapters", dependencies: ["SafetyNet"]),
        .testTarget(name: "SafetyNetAdaptersTests", dependencies: ["SafetyNetAdapters", "SafetyNet"]),
        .executableTarget(name: "CatalogAdapterCheck", dependencies: ["DisplayPowerAdapters", "DisplayPower"], path: "checks/catalog-adapter"),
        .executableTarget(name: "PowerSwitchCheck", dependencies: ["DisplayPowerAdapters", "DisplayKernel"], path: "checks/power-switch"),
        .executableTarget(name: "MainBrightnessCheck", dependencies: ["BrightnessAdapters", "Brightness", "DisplayKernel"], path: "checks/main-brightness"),
        .executableTarget(name: "DDCBrightnessCheck", dependencies: ["BrightnessAdapters", "Brightness", "DisplayKernel"], path: "checks/ddc-brightness"),
        .executableTarget(name: "GammaDimmingCheck", dependencies: ["BrightnessAdapters", "Brightness", "DisplayKernel"], path: "checks/gamma-dimming"),
        .executableTarget(name: "CrashHookCheck", dependencies: ["SafetyNetAdapters", "DisplayPowerAdapters"], path: "checks/crash-hook"),
        .executableTarget(name: "HelperBeater", dependencies: ["SafetyNetAdapters"], path: "checks/helper-beater"),
        .executableTarget(name: "SuspendingClockCheck", dependencies: ["SafetyNetAdapters"], path: "checks/suspending-clock"),
    ],
    swiftLanguageModes: [.v6]
)
