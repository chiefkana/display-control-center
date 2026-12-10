import DisplayKernel

@MainActor
public final class DragThrottle {
    public static let minimumInterval: Duration = .milliseconds(50)

    private struct LastSend {
        let instant: ContinuousClock.Instant
        let level: BrightnessLevel
    }

    private struct State {
        var lastSend: LastSend?
        var pending: BrightnessLevel?
        var work: ScheduledBrightnessWork?
    }

    private let scheduler: BrightnessScheduler
    private let now: @MainActor () -> ContinuousClock.Instant
    private let send: @MainActor (BrightnessLevel, DisplayID) -> Void
    private var states: [DisplayID: State] = [:]

    public init(
        scheduler: BrightnessScheduler,
        now: @escaping @MainActor () -> ContinuousClock.Instant,
        send: @escaping @MainActor (BrightnessLevel, DisplayID) -> Void
    ) {
        self.scheduler = scheduler
        self.now = now
        self.send = send
    }

    public func drag(to level: BrightnessLevel, on id: DisplayID) {
        var state = states[id, default: State()]
        defer { states[id] = state }
        guard let last = state.lastSend else {
            transmit(level, on: id, state: &state)
            return
        }
        if level == last.level {
            state.work?.cancel()
            state.work = nil
            state.pending = nil
            return
        }
        let remaining = Self.minimumInterval - (now() - last.instant)
        if state.pending == nil && remaining <= .zero {
            transmit(level, on: id, state: &state)
            return
        }
        state.pending = level
        if state.work == nil {
            state.work = scheduler.schedule(after: remaining) { [weak self] in
                self?.fireTrailingSend(on: id)
            }
        }
    }

    private func fireTrailingSend(on id: DisplayID) {
        guard var state = states[id] else { return }
        state.work = nil
        defer { states[id] = state }
        guard let level = state.pending else { return }
        transmit(level, on: id, state: &state)
    }

    private func transmit(_ level: BrightnessLevel, on id: DisplayID, state: inout State) {
        state.lastSend = LastSend(instant: now(), level: level)
        state.pending = nil
        send(level, id)
    }
}
