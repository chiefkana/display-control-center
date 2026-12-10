import CoreGraphics
import DisplayKernel
import Foundation

private typealias ConfigureDisplayEnabled = @convention(c) (CGDisplayConfigRef?, CGDirectDisplayID, Bool) -> CGError

private let skyLightPath = "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight"

private let configureDisplayEnabled: ConfigureDisplayEnabled? = {
    guard let handle = dlopen(skyLightPath, RTLD_LAZY),
          let symbol = dlsym(handle, "CGSConfigureDisplayEnabled") else { return nil }
    return unsafeBitCast(symbol, to: ConfigureDisplayEnabled.self)
}()

struct SkyLightDisplayConfigurationDriver: DisplayConfigurationDriver {
    static func prepare() {
        _ = configureDisplayEnabled
    }

    func begin() -> (config: CGDisplayConfigRef?, status: CGError) {
        var config: CGDisplayConfigRef?
        let status = CGBeginDisplayConfiguration(&config)
        return (config, status)
    }

    func configure(_ config: CGDisplayConfigRef?, display: DisplayID, enabled: Bool) throws(PowerSwitchError) -> CGError {
        guard let configureDisplayEnabled else { throw .symbolUnavailable }
        return configureDisplayEnabled(config, display.rawValue, enabled)
    }

    func complete(_ config: CGDisplayConfigRef?, option: CGConfigureOption) -> CGError {
        CGCompleteDisplayConfiguration(config, option)
    }

    func cancel(_ config: CGDisplayConfigRef?) {
        CGCancelDisplayConfiguration(config)
    }
}
