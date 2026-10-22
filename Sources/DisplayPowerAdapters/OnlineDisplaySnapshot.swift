import DisplayKernel

public struct OnlineDisplaySnapshot: Sendable, Hashable {
    public let id: DisplayID
    public let isMain: Bool
    public let isActive: Bool
    public let isInMirrorSet: Bool
    public let identity: DisplayIdentity
    public let name: String?
    public let width: Int
    public let height: Int

    public init(id: DisplayID, isMain: Bool, isActive: Bool, isInMirrorSet: Bool, identity: DisplayIdentity, name: String?, width: Int, height: Int) {
        self.id = id
        self.isMain = isMain
        self.isActive = isActive
        self.isInMirrorSet = isInMirrorSet
        self.identity = identity
        self.name = name
        self.width = width
        self.height = height
    }
}
