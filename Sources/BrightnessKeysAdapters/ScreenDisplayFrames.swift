import AppKit
import DisplayKernel

@MainActor
public struct ScreenDisplayFrames: DisplayFrameLookup {
    public init() {}

    public func frame(of id: DisplayID) -> CGRect? {
        NSScreen.screens.first { $0.displayID == id }?.frame
    }
}
