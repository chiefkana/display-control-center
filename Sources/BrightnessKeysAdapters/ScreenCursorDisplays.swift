import AppKit
import BrightnessKeys
import DisplayKernel

@MainActor
public struct ScreenCursorDisplays: CursorDisplays {
    public init() {}

    public func displayUnderCursor() -> DisplayID? {
        let displays = NSScreen.screens.compactMap { screen -> (id: DisplayID, frame: CGRect)? in
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
                return nil
            }
            return (DisplayID(number.uint32Value), screen.frame)
        }
        return CursorDisplayLookup.displayID(at: NSEvent.mouseLocation, in: displays)
    }
}
