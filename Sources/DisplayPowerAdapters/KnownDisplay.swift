import DisplayKernel

public struct KnownDisplay: Sendable, Hashable {
    public let identity: DisplayIdentity
    public let id: DisplayID
    public let name: String
    public let kind: DisplayKind
    public let resolution: Resolution

    public init(identity: DisplayIdentity, id: DisplayID, name: String, kind: DisplayKind, resolution: Resolution) {
        self.identity = identity
        self.id = id
        self.name = name
        self.kind = kind
        self.resolution = resolution
    }
}
