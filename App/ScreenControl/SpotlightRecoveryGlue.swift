import DisplayPowerAdapters
import DisplayPowerApp

@MainActor
final class SpotlightRecoveryGlue: SpotlightRecovery {
    private let controller: SpotlightRecoveryController

    init(controller: SpotlightRecoveryController) {
        self.controller = controller
    }

    func recoverIfOffScreen() {
        controller.recoverIfOffScreen()
    }
}
