import CoreGraphics
import DisplayKernel

struct SystemGammaDriver: GammaDriver {
    func setTransfer(maxIntensity: Float, for id: DisplayID) -> Int32 {
        CGSetDisplayTransferByFormula(
            id.rawValue,
            0, maxIntensity, 1,
            0, maxIntensity, 1,
            0, maxIntensity, 1
        ).rawValue
    }

    func resetTransfer() {
        CGDisplayRestoreColorSyncSettings()
    }
}
