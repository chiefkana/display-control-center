public enum BrightnessKey: Sendable, Hashable {
    case up
    case down
}

public struct KeyPress: Sendable, Hashable {
    public let key: BrightnessKey
    public let isFineStep: Bool

    public init(key: BrightnessKey, isFineStep: Bool) {
        self.key = key
        self.isFineStep = isFineStep
    }
}

public enum KeyStep {
    public static func size(isFineStep: Bool) -> Double {
        isFineStep ? 1.0 / 128.0 : 1.0 / 32.0
    }
}

public enum KeyOutcome: Sendable, Hashable {
    case handled
    case passedThrough
}
