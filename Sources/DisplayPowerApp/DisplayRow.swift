import Brightness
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
    public let brightness: Double
    public let brightnessMode: BrightnessMode
    public let isBrightnessLocked: Bool
    public var isSoftwareDimmed: Bool { brightnessMode == .softwareDimming }

    public init(
        id: DisplayID, name: String, tag: DisplayTag, resolution: Resolution, state: DisplayState, isToggleLocked: Bool,
        brightness: Double, brightnessMode: BrightnessMode, isBrightnessLocked: Bool
    ) {
        self.id = id
        self.name = name
        self.tag = tag
        self.resolution = resolution
        self.state = state
        self.isToggleLocked = isToggleLocked
        self.brightness = brightness
        self.brightnessMode = brightnessMode
        self.isBrightnessLocked = isBrightnessLocked
    }

    public func withBrightness(_ level: Double) -> DisplayRow {
        DisplayRow(
            id: id, name: name, tag: tag, resolution: resolution, state: state, isToggleLocked: isToggleLocked,
            brightness: level, brightnessMode: brightnessMode, isBrightnessLocked: isBrightnessLocked)
    }
}
