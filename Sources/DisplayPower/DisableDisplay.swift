import DisplayKernel

@MainActor
public final class DisableDisplay {
    private let list: DisplayList
    private let memory: DisabledDisplayMemory
    private let powerSwitch: DisplayPowerSwitch

    public init(list: DisplayList, memory: DisabledDisplayMemory, powerSwitch: DisplayPowerSwitch) {
        self.list = list
        self.memory = memory
        self.powerSwitch = powerSwitch
    }

    public func callAsFunction(_ id: DisplayID) throws {
        if let refusal = list.disableRefusal(id) { throw refusal }
        try powerSwitch.disable(id)
        memory.remember(id)
    }
}
