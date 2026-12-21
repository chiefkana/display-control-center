import BrightnessKeysAdapters
import DisplayPowerApp

@MainActor
final class BrightnessKeysGlue: BrightnessKeyService {
    private let controller: BrightnessKeyTapController

    init(controller: BrightnessKeyTapController) {
        self.controller = controller
    }

    var status: BrightnessKeyStatus {
        switch controller.state {
        case .stopped: .stopped
        case .needsPermission: .needsPermission
        case .running: .running
        case .failed: .failed
        }
    }

    func start() {
        controller.start()
    }

    func refresh() {
        controller.refresh()
    }

    func stop() {
        controller.stop()
    }
}
