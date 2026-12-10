import DisplayKernel

@MainActor
public protocol DimmedDisplays {
    func displayIDs() -> [DisplayID]
}
