import DisplayKernel

@MainActor
public final class RestoreAllDisplays {
    private let list: DisplayList
    private let memory: DisabledDisplayMemory
    private let powerSwitch: DisplayPowerSwitch

    public init(list: DisplayList, memory: DisabledDisplayMemory, powerSwitch: DisplayPowerSwitch) {
        self.list = list
        self.memory = memory
        self.powerSwitch = powerSwitch
    }

    public func callAsFunction() throws {
        list.forgetUnplugged()
        let errors = list.entries()
            .filter { $0.state == .disabled || !$0.display.isInArrangement }
            .compactMap { entry in caughtError { try restore(entry.display) } }
        if let first = errors.first { throw first }
    }

    private func restore(_ display: ConnectedDisplay) throws {
        if !display.isInArrangement { try powerSwitch.enable(display.id) }
        memory.forget(display.id)
    }
}
