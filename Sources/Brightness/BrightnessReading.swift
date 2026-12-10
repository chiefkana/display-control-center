public struct BrightnessReading: Sendable, Hashable {
    public let level: BrightnessLevel
    public let mode: BrightnessMode

    public init(level: BrightnessLevel, mode: BrightnessMode) {
        self.level = level
        self.mode = mode
    }
}
