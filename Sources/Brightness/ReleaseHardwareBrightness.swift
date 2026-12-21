import DisplayKernel

@MainActor
public final class ReleaseHardwareBrightness {
    private let hardware: HardwareBrightness
    private let claims: BrightnessClaims

    public init(hardware: HardwareBrightness, claims: BrightnessClaims) {
        self.hardware = hardware
        self.claims = claims
    }

    public func callAsFunction() {
        for id in claims.claimedDisplayIDs() {
            guard let claim = claims.claim(for: id) else { continue }
            try? hardware.set(claim.own, for: id)
        }
    }
}
