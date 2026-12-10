import Brightness
import DisplayKernel
import DisplayPower

@MainActor
public protocol CursorDisplays {
    func displayUnderCursor() -> DisplayID?
}

@MainActor
public protocol BrightnessIndicator {
    func show(_ level: BrightnessLevel, on id: DisplayID, mode: BrightnessMode)
}

@MainActor
public protocol DisplayStates {
    func state(of id: DisplayID) -> DisplayState?
}
