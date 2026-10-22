import DisplayKernel

public struct ConnectedDisplay: Sendable, Hashable {
    public let id: DisplayID
    public let name: String
    public let kind: DisplayKind
    public let resolution: Resolution
    public let isInArrangement: Bool

    public init(id: DisplayID, name: String, kind: DisplayKind, resolution: Resolution, isInArrangement: Bool) {
        self.id = id
        self.name = name
        self.kind = kind
        self.resolution = resolution
        self.isInArrangement = isInArrangement
    }
}
