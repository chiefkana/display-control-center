import DisplayKernel

@MainActor
public final class CurrentBrightness {
    private let hardware: HardwareBrightness
    private let memory: DimmingMemory

    public init(hardware: HardwareBrightness, memory: DimmingMemory) {
        self.hardware = hardware
        self.memory = memory
    }

    public func callAsFunction(_ id: DisplayID) -> BrightnessReading {
        if hardware.isControllable(id) {
            return BrightnessReading(level: hardware.level(of: id) ?? .full, mode: .hardware)
        }
        return BrightnessReading(level: memory.level(for: id) ?? .full, mode: .softwareDimming)
    }
}
