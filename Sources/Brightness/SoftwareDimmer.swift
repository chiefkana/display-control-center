import DisplayKernel

@MainActor
public protocol SoftwareDimmer {
    func apply(_ level: BrightnessLevel, to id: DisplayID) throws
}
