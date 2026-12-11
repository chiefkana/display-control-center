import AppKit
import DisplayKernel

extension NSScreen {
    public var displayID: DisplayID? {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber).map { DisplayID($0.uint32Value) }
    }
}
