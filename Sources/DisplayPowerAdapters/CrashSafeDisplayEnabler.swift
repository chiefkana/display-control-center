import CoreGraphics
import DisplayKernel
import Foundation

public struct CrashSafeDisplayEnabler: Sendable {
    public static let suiteName = "com.kaspi.ScreenControl"

    private let driver: DisplayConfigurationDriver
    private let knownIDs: @Sendable () -> [DisplayID]

    init(driver: DisplayConfigurationDriver, knownIDs: @escaping @Sendable () -> [DisplayID]) {
        self.driver = driver
        self.knownIDs = knownIDs
    }

    public init(defaults: UserDefaults = UserDefaults(suiteName: Self.suiteName) ?? .standard) {
        nonisolated(unsafe) let defaults = defaults
        self.init(driver: SkyLightDisplayConfigurationDriver()) {
            UserDefaultsKnownDisplayMemory(defaults: defaults).records().map(\.id)
        }
    }

    public func prepare() {
        SkyLightDisplayConfigurationDriver.prepare()
    }

    public func enableAll() throws {
        var firstError: PowerSwitchError?
        for id in uniqueKnownIDs() {
            do {
                try enable(id)
            } catch {
                firstError = firstError ?? error
            }
        }
        if let firstError { throw firstError }
    }

    private func uniqueKnownIDs() -> [DisplayID] {
        var seen = Set<DisplayID>()
        return knownIDs().filter { seen.insert($0).inserted }
    }

    private func enable(_ id: DisplayID) throws(PowerSwitchError) {
        let (config, beginStatus) = driver.begin()
        try require(beginStatus, at: .begin)
        try configure(config, id)
        try require(driver.complete(config, option: .forSession), at: .complete)
    }

    private func configure(_ config: CGDisplayConfigRef?, _ id: DisplayID) throws(PowerSwitchError) {
        do {
            try require(driver.configure(config, display: id, enabled: true), at: .configure)
        } catch {
            driver.cancel(config)
            throw error
        }
    }

    private func require(_ status: CGError, at step: PowerSwitchError.Step) throws(PowerSwitchError) {
        guard status == .success else { throw .configurationFailed(step: step, code: status.rawValue) }
    }
}
