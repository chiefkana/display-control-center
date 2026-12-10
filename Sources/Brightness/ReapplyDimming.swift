import DisplayKernel

@MainActor
public final class ReapplyDimming {
    private let displays: DimmedDisplays
    private let hardware: HardwareBrightness
    private let dimmer: SoftwareDimmer
    private let memory: DimmingMemory

    public init(
        displays: DimmedDisplays,
        hardware: HardwareBrightness,
        dimmer: SoftwareDimmer,
        memory: DimmingMemory
    ) {
        self.displays = displays
        self.hardware = hardware
        self.dimmer = dimmer
        self.memory = memory
    }

    public func callAsFunction() throws {
        var firstError: Error?
        for id in displays.displayIDs() {
            do {
                try reapply(id)
            } catch {
                firstError = firstError ?? error
            }
        }
        if let firstError { throw firstError }
    }

    private func reapply(_ id: DisplayID) throws {
        guard !hardware.isControllable(id), let level = memory.level(for: id) else { return }
        try dimmer.apply(level, to: id)
    }
}
