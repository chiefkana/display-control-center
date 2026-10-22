import DisplayKernel

@MainActor
public final class HandleDisplaysChanged {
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
        forgetReEnabledByMacOS()
        let errors = reconnectUnremembered() + rescueIfNoneEnabled()
        if let first = errors.first { throw first }
    }

    private func forgetReEnabledByMacOS() {
        list.entries()
            .filter { $0.state == .disabled && $0.display.isInArrangement }
            .forEach { memory.forget($0.display.id) }
    }

    private func reconnectUnremembered() -> [Error] {
        list.entries()
            .filter { $0.state == .enabled && !$0.display.isInArrangement }
            .compactMap { entry in failure { try powerSwitch.enable(entry.display.id) } }
    }

    private func rescueIfNoneEnabled() -> [Error] {
        let entries = list.entries()
        guard !entries.contains(where: { $0.state == .enabled }) else { return [] }
        guard let id = rescueCandidate(in: entries) else { return [] }
        let error = failure {
            try powerSwitch.enable(id)
            memory.forget(id)
        }
        return error.map { [$0] } ?? []
    }

    private func rescueCandidate(in entries: [DisplayEntry]) -> DisplayID? {
        if let main = entries.first(where: { $0.display.kind == .main }) { return main.display.id }
        return memory.disabledIDs().last
    }

    private func failure(of action: () throws -> Void) -> Error? {
        do { try action() } catch { return error }
        return nil
    }
}
