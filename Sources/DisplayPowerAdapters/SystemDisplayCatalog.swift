import DisplayPower

@MainActor
public struct SystemDisplayCatalog: DisplayCatalog {
    private let reader = CoreGraphicsDisplayReader()
    private let registry = IORegistryConnectionReader()
    private let assembler: CatalogAssembler

    public init(memory: KnownDisplayMemory = UserDefaultsKnownDisplayMemory()) {
        assembler = CatalogAssembler(memory: memory)
    }

    public func connectedDisplays() -> [ConnectedDisplay] {
        assembler.assemble(online: reader.onlineDisplays(), connections: registry.connections())
    }
}
