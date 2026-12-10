import Brightness

@MainActor
public final class HandleBrightnessKey {
    private let cursor: CursorDisplays
    private let states: DisplayStates
    private let current: CurrentBrightness
    private let set: SetBrightness
    private let indicator: BrightnessIndicator

    public init(
        cursor: CursorDisplays,
        states: DisplayStates,
        current: CurrentBrightness,
        set: SetBrightness,
        indicator: BrightnessIndicator
    ) {
        self.cursor = cursor
        self.states = states
        self.current = current
        self.set = set
        self.indicator = indicator
    }

    public func callAsFunction(_ press: KeyPress) -> KeyOutcome {
        guard let id = cursor.displayUnderCursor(), states.state(of: id) == .enabled else {
            return .passedThrough
        }
        let step = KeyStep.size(isFineStep: press.isFineStep)
        let delta = press.key == .up ? step : -step
        let target = BrightnessLevel(current(id).level.value + delta)
        guard let reading = try? set(target, for: id) else {
            return .handled
        }
        indicator.show(reading.level, on: id, mode: reading.mode)
        return .handled
    }
}
