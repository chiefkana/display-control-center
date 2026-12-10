import Brightness
import DisplayKernel

@MainActor
public final class RestoreDimming {
    private let displays: DimmedDisplays
    private let hardware: HardwareBrightness
    private let dimmer: SoftwareDimmer
    private let memory: DimmingMemory

    public init(displays: DimmedDisplays, hardware: HardwareBrightness, dimmer: SoftwareDimmer, memory: DimmingMemory) {
        self.displays = displays
        self.hardware = hardware
        self.dimmer = dimmer
        self.memory = memory
    }

    public func callAsFunction() {
        for id in displays.displayIDs() where isSoftwareDimmed(id) {
            try? dimmer.apply(.full, to: id)
        }
    }

    private func isSoftwareDimmed(_ id: DisplayID) -> Bool {
        guard !hardware.isControllable(id), let level = memory.level(for: id) else { return false }
        return level < .full
    }
}
