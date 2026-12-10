import BrightnessKeys

public enum TapDisposition: Sendable, Hashable {
    case consume
    case passThrough
}

public enum EventTapDecision {
    public static func disposition(for outcome: KeyOutcome?) -> TapDisposition {
        outcome == .handled ? .consume : .passThrough
    }
}
