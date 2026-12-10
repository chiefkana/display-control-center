import DisplayKernel

@MainActor
public final class SetBrightness {
    private let hardware: HardwareBrightness
    private let dimmer: SoftwareDimmer
    private let memory: DimmingMemory

    public init(hardware: HardwareBrightness, dimmer: SoftwareDimmer, memory: DimmingMemory) {
        self.hardware = hardware
        self.dimmer = dimmer
        self.memory = memory
    }

    @discardableResult
    public func callAsFunction(_ level: BrightnessLevel, for id: DisplayID) throws -> BrightnessMode {
        if hardware.isControllable(id) {
            try hardware.set(level, for: id)
            return .hardware
        }
        let dimmed = max(level, .dimmingFloor)
        try dimmer.apply(dimmed, to: id)
        memory.remember(dimmed, for: id)
        return .softwareDimming
    }
}
