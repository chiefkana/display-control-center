import DisplayKernel

@MainActor
public final class DisplayList {
    private let catalog: DisplayCatalog
    private let memory: DisabledDisplayMemory

    public init(catalog: DisplayCatalog, memory: DisabledDisplayMemory) {
        self.catalog = catalog
        self.memory = memory
    }

    public func forgetUnplugged() {
        let connectedIDs = Set(catalog.connectedDisplays().map(\.id))
        Set(memory.disabledIDs()).subtracting(connectedIDs).forEach(memory.forget)
    }

    public func canDisable(_ id: DisplayID) -> Bool {
        disableRefusal(id) == nil
    }

    public func disableRefusal(_ id: DisplayID) -> DisableRefusal? {
        let all = entries()
        guard let entry = all.first(where: { $0.display.id == id }) else { return .notConnected }
        guard entry.state == .enabled else { return .alreadyDisabled }
        return all.filter { $0.state == .enabled }.count > 1 ? nil : .lastEnabledDisplay
    }

    public func entries() -> [DisplayEntry] {
        let connected = catalog.connectedDisplays()
        let disabledIDs = Set(memory.disabledIDs())
        return connected.map { display in
            DisplayEntry(display: display, state: disabledIDs.contains(display.id) ? .disabled : .enabled)
        }
    }
}
