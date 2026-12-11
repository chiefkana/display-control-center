import Brightness
import BrightnessKeys
import DisplayKernel

@MainActor
public final class IndicatorPresenter: BrightnessIndicator {
    private let window: IndicatorWindowing
    private let scheduler: BrightnessScheduler
    private let visibleFor: Duration
    private var visibleOn: DisplayID?
    private var pendingHide: ScheduledBrightnessWork?

    public init(window: IndicatorWindowing, scheduler: BrightnessScheduler, visibleFor: Duration = .seconds(1.5)) {
        self.window = window
        self.scheduler = scheduler
        self.visibleFor = visibleFor
    }

    public func show(_ level: BrightnessLevel, on id: DisplayID, mode: BrightnessMode) {
        if visibleOn != id {
            hideVisible()
        }
        pendingHide?.cancel()
        window.show(IndicatorContent(level: level, mode: mode), on: id)
        visibleOn = id
        pendingHide = scheduler.schedule(after: visibleFor) { [weak self] in
            self?.hideVisible()
        }
    }

    private func hideVisible() {
        pendingHide?.cancel()
        pendingHide = nil
        guard let id = visibleOn else { return }
        visibleOn = nil
        window.hide(on: id)
    }
}
