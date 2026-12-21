import DisplayKernel

@MainActor
public final class ClaimedHardwareBrightness: HardwareBrightness {
    private let hardware: HardwareBrightness
    private let claims: BrightnessClaims

    public init(hardware: HardwareBrightness, claims: BrightnessClaims) {
        self.hardware = hardware
        self.claims = claims
    }

    public func isControllable(_ id: DisplayID) -> Bool {
        hardware.isControllable(id)
    }

    public func level(of id: DisplayID) -> BrightnessLevel? {
        hardware.level(of: id)
    }

    public func set(_ level: BrightnessLevel, for id: DisplayID) throws {
        let own = claims.claim(for: id)?.own ?? hardware.level(of: id)
        try hardware.set(level, for: id)
        guard let own else { return }
        claims.remember(BrightnessClaim(own: own, app: level), for: id)
    }
}
