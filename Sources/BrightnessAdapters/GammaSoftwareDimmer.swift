import Brightness
import DisplayKernel

@MainActor
public final class GammaSoftwareDimmer: SoftwareDimmer {
    private let driver: GammaDriver
    private var dimmedLevels: [DisplayID: BrightnessLevel] = [:]

    public convenience init() {
        self.init(driver: SystemGammaDriver())
    }

    init(driver: GammaDriver) {
        self.driver = driver
    }

    public func apply(_ level: BrightnessLevel, to id: DisplayID) throws {
        if level == .full {
            restore(id)
        } else {
            try dim(id, to: level)
        }
    }

    private func dim(_ id: DisplayID, to level: BrightnessLevel) throws {
        try transfer(level, for: id)
        dimmedLevels[id] = level
    }

    private func restore(_ id: DisplayID) {
        driver.resetTransfer()
        dimmedLevels[id] = nil
        for (other, level) in dimmedLevels.sorted(by: { $0.key.rawValue < $1.key.rawValue }) {
            do {
                try transfer(level, for: other)
            } catch {
                dimmedLevels[other] = nil
            }
        }
    }

    private func transfer(_ level: BrightnessLevel, for id: DisplayID) throws {
        let status = driver.setTransfer(maxIntensity: Float(level.value), for: id)
        if status != 0 { throw BrightnessError.dimmingFailed(code: status) }
    }
}
