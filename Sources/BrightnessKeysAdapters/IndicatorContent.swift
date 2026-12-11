import Brightness

public struct IndicatorContent: Sendable, Hashable {
    public let level: BrightnessLevel
    public let mode: BrightnessMode

    public init(level: BrightnessLevel, mode: BrightnessMode) {
        self.level = level
        self.mode = mode
    }

    public var percent: Int { Int((level.value * 100).rounded()) }
    public var fillFraction: Double { level.value }
    public var isSoftwareDimmed: Bool { mode == .softwareDimming }

    public var caption: String {
        isSoftwareDimmed ? "\(percent)% · Software dimming" : "\(percent)%"
    }

    public var symbolName: String {
        level.value < 0.5 ? "sun.min" : "sun.max"
    }
}
