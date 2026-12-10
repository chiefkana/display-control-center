import BrightnessAdapters
import BrightnessPanel
import DisplayKernel

@MainActor
struct DDCProber: DisplayProbing {
    let ddc: DDCBrightness

    func probe(_ ids: [DisplayID]) async {
        await ddc.probe(ids)
    }
}

@MainActor
final class BrightnessFailureRelay {
    weak var adapter: BrightnessPanelAdapter?

    func report(_ error: Error, for id: DisplayID) {
        adapter?.reportFailure(error, for: id)
    }
}
