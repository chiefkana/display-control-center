import Brightness
import DisplayKernel
import Foundation

@MainActor
public final class UserDefaultsDimmingMemory: DimmingMemory {
    private static let storageKey = "dimmingLevels"

    private let defaults: UserDefaults
    private let key: (DisplayID) -> String

    public init(defaults: UserDefaults = .standard, key: @escaping (DisplayID) -> String) {
        self.defaults = defaults
        self.key = key
    }

    public func level(for id: DisplayID) -> BrightnessLevel? {
        storedLevels()?[key(id)].map(BrightnessLevel.init)
    }

    public func remember(_ level: BrightnessLevel, for id: DisplayID) {
        var levels = storedLevels() ?? [:]
        levels[key(id)] = level.value
        defaults.set(levels, forKey: Self.storageKey)
    }

    private func storedLevels() -> [String: Double]? {
        defaults.dictionary(forKey: Self.storageKey) as? [String: Double]
    }
}
