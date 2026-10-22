import DisplayKernel
import DisplayPower

public enum DisplayTag: Sendable, Hashable {
    case main
    case external
}

public struct DisplayRow: Sendable, Hashable, Identifiable {
    public let id: DisplayID
    public let name: String
    public let tag: DisplayTag
    public let resolution: Resolution
    public let state: DisplayState
    public let isToggleLocked: Bool

    public init(id: DisplayID, name: String, tag: DisplayTag, resolution: Resolution, state: DisplayState, isToggleLocked: Bool) {
        self.id = id
        self.name = name
        self.tag = tag
        self.resolution = resolution
        self.state = state
        self.isToggleLocked = isToggleLocked
    }
}
