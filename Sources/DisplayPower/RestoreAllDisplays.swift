import DisplayKernel

@MainActor
public final class RestoreAllDisplays {
    private let list: DisplayList
    private let memory: DisabledDisplayMemory
    private let powerSwitch: DisplayPowerSwitch
    private let knownDisplayIDs: KnownDisplayIDs

    public init(
        list: DisplayList, memory: DisabledDisplayMemory, powerSwitch: DisplayPowerSwitch,
        knownDisplayIDs: KnownDisplayIDs
    ) {
        self.list = list
        self.memory = memory
        self.powerSwitch = powerSwitch
        self.knownDisplayIDs = knownDisplayIDs
    }

    public func callAsFunction() throws {
        list.forgetUnplugged()
        let entries = list.entries()
        let errors = entries
            .filter { $0.state == .disabled || !$0.display.isInArrangement }
            .compactMap { entry in caughtError { try restore(entry.display) } }
        enableUnlisted(listedIDs: Set(entries.map(\.display.id)))
        if let first = errors.first { throw first }
    }

    private func enableUnlisted(listedIDs: Set<DisplayID>) {
        for id in knownDisplayIDs.knownIDs() where !listedIDs.contains(id) {
            try? powerSwitch.enable(id)
        }
    }

    private func restore(_ display: ConnectedDisplay) throws {
        if !display.isInArrangement { try powerSwitch.enable(display.id) }
        memory.forget(display.id)
    }
}
