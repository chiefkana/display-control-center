import DisplayKernel

@MainActor
public final class EnableDisplay {
    private let memory: DisabledDisplayMemory
    private let powerSwitch: DisplayPowerSwitch

    public init(memory: DisabledDisplayMemory, powerSwitch: DisplayPowerSwitch) {
        self.memory = memory
        self.powerSwitch = powerSwitch
    }

    public func callAsFunction(_ id: DisplayID) throws {
        try powerSwitch.enable(id)
        memory.forget(id)
    }
}
