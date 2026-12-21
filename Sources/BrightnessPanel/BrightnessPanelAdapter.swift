import Brightness
import DisplayKernel
import DisplayPowerApp

@MainActor
public final class BrightnessPanelAdapter: PanelBrightness {
    public var onFailure: (@MainActor (DisplayID, Error) -> Void)?

    private let setBrightness: SetBrightness
    private let currentBrightness: CurrentBrightness
    private let hardware: HardwareBrightness
    private let dimmer: SoftwareDimmer
    private let memory: DimmingMemory
    private let reapply: ReapplyDimming
    private let reapplyClaim: ReapplyClaimedBrightness
    private let prober: DisplayProbing
    private let scheduler: BrightnessScheduler
    private let shouldThrottle: @MainActor (DisplayID) -> Bool
    private let now: @MainActor () -> ContinuousClock.Instant
    private lazy var throttle = DragThrottle(scheduler: scheduler, now: now) { [weak self] level, id in
        self?.send(level, to: id)
    }

    public init(
        setBrightness: SetBrightness,
        currentBrightness: CurrentBrightness,
        hardware: HardwareBrightness,
        dimmer: SoftwareDimmer,
        memory: DimmingMemory,
        reapply: ReapplyDimming,
        reapplyClaimedBrightness: ReapplyClaimedBrightness,
        prober: DisplayProbing,
        scheduler: BrightnessScheduler,
        shouldThrottle: @escaping @MainActor (DisplayID) -> Bool = { _ in true },
        now: @escaping @MainActor () -> ContinuousClock.Instant = { .now }
    ) {
        self.setBrightness = setBrightness
        self.currentBrightness = currentBrightness
        self.hardware = hardware
        self.dimmer = dimmer
        self.memory = memory
        self.reapply = reapply
        self.reapplyClaim = reapplyClaimedBrightness
        self.prober = prober
        self.scheduler = scheduler
        self.shouldThrottle = shouldThrottle
        self.now = now
    }

    public func reading(for id: DisplayID) -> BrightnessReading {
        currentBrightness(id)
    }

    public func drag(to level: BrightnessLevel, on id: DisplayID) {
        if shouldThrottle(id) {
            throttle.drag(to: level, on: id)
        } else {
            send(level, to: id)
        }
    }

    public func reapplyDimming() throws {
        try reapply()
    }

    public func reapplyClaimedBrightness() throws {
        try reapplyClaim()
    }

    public func reportFailure(_ error: Error, for id: DisplayID) {
        onFailure?(id, error)
    }

    public func probe(_ ids: [DisplayID]) async {
        await prober.probe(ids)
        ids.forEach(clearSoftwareDimmingIfHardwareControllable)
    }

    private func send(_ level: BrightnessLevel, to id: DisplayID) {
        do {
            try setBrightness(level, for: id)
        } catch {
            reportFailure(error, for: id)
        }
    }

    private func clearSoftwareDimmingIfHardwareControllable(_ id: DisplayID) {
        guard hardware.isControllable(id), let remembered = memory.level(for: id), remembered < .full else { return }
        guard (try? dimmer.apply(.full, to: id)) != nil else { return }
        memory.remember(.full, for: id)
    }
}
