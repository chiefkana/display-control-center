import Brightness
import DisplayKernel

@MainActor
public protocol PanelBrightness: AnyObject {
    var onFailure: (@MainActor (DisplayID, Error) -> Void)? { get set }

    func reading(for id: DisplayID) -> BrightnessReading
    func drag(to level: BrightnessLevel, on id: DisplayID)
    func reapplyDimming() throws
    func reapplyClaimedBrightness() throws
    func probe(_ ids: [DisplayID]) async
}
