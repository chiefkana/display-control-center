import DisplayKernel

@MainActor
public protocol DimmingMemory {
    func level(for id: DisplayID) -> BrightnessLevel?
    func remember(_ level: BrightnessLevel, for id: DisplayID)
}
