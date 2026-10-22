public struct RegistryConnection: Sendable, Hashable {
    public let isMain: Bool
    public let identity: DisplayIdentity

    public init(isMain: Bool, identity: DisplayIdentity) {
        self.isMain = isMain
        self.identity = identity
    }
}
