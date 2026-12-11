import AppKit
import BrightnessKeys
import DisplayKernel

@MainActor
public struct ScreenCursorDisplays: CursorDisplays {
    public init() {}

    public func displayUnderCursor() -> DisplayID? {
        let displays = NSScreen.screens.compactMap { screen -> (id: DisplayID, frame: CGRect)? in
            guard let id = screen.displayID else { return nil }
            return (id, screen.frame)
        }
        return CursorDisplayLookup.displayID(at: NSEvent.mouseLocation, in: displays)
    }
}
