import DisplayKernel

@MainActor
public protocol BrightnessClaims {
    func claim(for id: DisplayID) -> BrightnessClaim?
    func remember(_ claim: BrightnessClaim, for id: DisplayID)
    func claimedDisplayIDs() -> [DisplayID]
}
