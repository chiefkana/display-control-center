import CoreGraphics
import DisplayKernel
import DisplayPower

@MainActor
public final class SkyLightPowerSwitch: DisplayPowerSwitch {
    private let driver: DisplayConfigurationDriver

    public convenience init() {
        self.init(driver: SkyLightDisplayConfigurationDriver())
    }

    init(driver: DisplayConfigurationDriver) {
        self.driver = driver
    }

    public func enable(_ id: DisplayID) throws {
        try apply(id, enabled: true)
    }

    public func disable(_ id: DisplayID) throws {
        try apply(id, enabled: false)
    }

    private func apply(_ id: DisplayID, enabled: Bool) throws {
        let (config, beginStatus) = driver.begin()
        try require(beginStatus, at: .begin)
        try configure(config, id, enabled: enabled)
        try require(driver.complete(config, option: .forSession), at: .complete)
    }

    private func configure(_ config: CGDisplayConfigRef?, _ id: DisplayID, enabled: Bool) throws {
        do {
            try require(driver.configure(config, display: id, enabled: enabled), at: .configure)
        } catch {
            driver.cancel(config)
            throw error
        }
    }

    private func require(_ status: CGError, at step: PowerSwitchError.Step) throws {
        guard status == .success else {
            throw PowerSwitchError.configurationFailed(step: step, code: status.rawValue)
        }
    }
}
