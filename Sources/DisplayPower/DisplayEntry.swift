public enum DisplayState: Sendable, Hashable {
    case enabled
    case disabled
}

public struct DisplayEntry: Sendable, Hashable {
    public let display: ConnectedDisplay
    public let state: DisplayState

    public init(display: ConnectedDisplay, state: DisplayState) {
        self.display = display
        self.state = state
    }

    var isActive: Bool { state == .enabled && display.isInArrangement }
}
