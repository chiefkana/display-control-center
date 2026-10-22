import DisplayKernel

@MainActor
public protocol DisplayPowerSwitch {
    func enable(_ id: DisplayID) throws
    func disable(_ id: DisplayID) throws
}
