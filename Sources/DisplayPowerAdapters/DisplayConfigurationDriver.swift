import CoreGraphics
import DisplayKernel

@MainActor
protocol DisplayConfigurationDriver {
    func begin() -> (config: CGDisplayConfigRef?, status: CGError)
    func configure(_ config: CGDisplayConfigRef?, display: DisplayID, enabled: Bool) throws(PowerSwitchError) -> CGError
    func complete(_ config: CGDisplayConfigRef?, option: CGConfigureOption) -> CGError
    func cancel(_ config: CGDisplayConfigRef?)
}
