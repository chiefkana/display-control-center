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
        memory.disabledIDs().subtracting(connectedIDs).forEach(memory.forget)
    }

    public func entries() -> [DisplayEntry] {
        let connected = catalog.connectedDisplays()
        let disabledIDs = memory.disabledIDs()
        return connected.map { display in
            DisplayEntry(display: display, state: disabledIDs.contains(display.id) ? .disabled : .enabled)
        }
    }
}
