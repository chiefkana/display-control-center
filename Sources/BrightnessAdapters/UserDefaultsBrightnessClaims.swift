import Brightness
import DisplayKernel
import Foundation

@MainActor
public final class UserDefaultsBrightnessClaims: BrightnessClaims {
    private static let storageKey = "brightnessClaims"
    private static let ownKey = "own"
    private static let appKey = "app"

    private let defaults: UserDefaults
    private let key: (DisplayID) -> String
    private let displays: @MainActor () -> [DisplayID]

    public init(
        defaults: UserDefaults = .standard,
        key: @escaping (DisplayID) -> String,
        displays: @escaping @MainActor () -> [DisplayID]
    ) {
        self.defaults = defaults
        self.key = key
        self.displays = displays
    }

    public func claim(for id: DisplayID) -> BrightnessClaim? {
        guard let entry = storedClaims()?[key(id)] else { return nil }
        guard let own = entry[Self.ownKey], let app = entry[Self.appKey] else { return nil }
        return BrightnessClaim(own: BrightnessLevel(own), app: BrightnessLevel(app))
    }

    public func remember(_ claim: BrightnessClaim, for id: DisplayID) {
        var claims = storedClaims() ?? [:]
        claims[key(id)] = [
            Self.ownKey: claim.own.value,
            Self.appKey: claim.app.value,
        ]
        defaults.set(claims, forKey: Self.storageKey)
    }

    public func claimedDisplayIDs() -> [DisplayID] {
        guard let claims = storedClaims() else { return [] }
        return displays().filter { claims[key($0)] != nil }
    }

    private func storedClaims() -> [String: [String: Double]]? {
        defaults.dictionary(forKey: Self.storageKey) as? [String: [String: Double]]
    }
}
