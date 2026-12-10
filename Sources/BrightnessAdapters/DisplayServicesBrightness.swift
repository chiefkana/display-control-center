import Brightness
import DisplayKernel

@MainActor
public final class DisplayServicesBrightness: HardwareBrightness {
    private let driver: DisplayServicesDriver
    private let isMainDisplay: (DisplayID) -> Bool

    public convenience init(isMainDisplay: @escaping (DisplayID) -> Bool) {
        self.init(driver: SystemDisplayServicesDriver(), isMainDisplay: isMainDisplay)
    }

    init(driver: DisplayServicesDriver, isMainDisplay: @escaping (DisplayID) -> Bool) {
        self.driver = driver
        self.isMainDisplay = isMainDisplay
    }

    public func isControllable(_ id: DisplayID) -> Bool {
        isMainDisplay(id) && driver.isAvailable && driver.canChangeBrightness(id)
    }

    public func level(of id: DisplayID) -> BrightnessLevel? {
        guard isControllable(id), let value = driver.brightness(of: id) else { return nil }
        return BrightnessLevel(Double(value))
    }

    public func set(_ level: BrightnessLevel, for id: DisplayID) throws {
        guard isMainDisplay(id) else { throw BrightnessError.notControllable }
        guard driver.isAvailable else { throw BrightnessError.symbolUnavailable }
        guard driver.canChangeBrightness(id) else { throw BrightnessError.notControllable }
        let status = driver.setBrightness(Float(level.value), for: id)
        if status != 0 { throw BrightnessError.setFailed(code: status) }
    }
}
