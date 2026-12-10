public struct BrightnessLevel: Sendable, Hashable, Comparable {
    public static let full = BrightnessLevel(1)
    public static let dimmingFloor = BrightnessLevel(0.1)

    public let value: Double

    public init(_ value: Double) {
        self.value = value.isNaN ? 0 : min(max(value, 0), 1)
    }

    public static func < (lhs: BrightnessLevel, rhs: BrightnessLevel) -> Bool {
        lhs.value < rhs.value
    }
}
