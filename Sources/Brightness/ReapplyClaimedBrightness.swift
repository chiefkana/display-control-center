import DisplayKernel

@MainActor
public final class ReapplyClaimedBrightness {
    private let hardware: HardwareBrightness
    private let claims: BrightnessClaims

    public init(hardware: HardwareBrightness, claims: BrightnessClaims) {
        self.hardware = hardware
        self.claims = claims
    }

    public func callAsFunction() throws {
        var firstError: Error?
        for id in claims.claimedDisplayIDs() {
            do {
                try reapply(id)
            } catch {
                firstError = firstError ?? error
            }
        }
        if let firstError { throw firstError }
    }

    private func reapply(_ id: DisplayID) throws {
        guard let claim = claims.claim(for: id), let level = hardware.level(of: id) else { return }
        if abs(level.value - claim.own.value) <= 0.01 {
            try hardware.set(claim.app, for: id)
        } else if abs(level.value - claim.app.value) > 0.01 {
            claims.remember(BrightnessClaim(own: level, app: level), for: id)
        }
    }
}
