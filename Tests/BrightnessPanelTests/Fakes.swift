import Brightness
import DisplayKernel
import DisplayPower
import DisplayPowerApp
import Foundation
import BrightnessPanel

let mainDisplay = DisplayID(1)
let dell = DisplayID(2)
let lg = DisplayID(3)

struct PortFailure: Error, Equatable {}

struct Command: Equatable {
    let level: BrightnessLevel
    let id: DisplayID
}

@MainActor
final class EventLog {
    private(set) var events: [String] = []

    func record(_ event: String) { events.append(event) }
}

@MainActor
final class FakeHardware: HardwareBrightness {
    var controllable: Set<DisplayID>
    var levels: [DisplayID: BrightnessLevel]
    var failure: PortFailure?
    private(set) var commands: [Command] = []

    init(controllable: Set<DisplayID> = [], levels: [DisplayID: BrightnessLevel] = [:]) {
        self.controllable = controllable
        self.levels = levels
    }

    func isControllable(_ id: DisplayID) -> Bool { controllable.contains(id) }

    func level(of id: DisplayID) -> BrightnessLevel? { levels[id] }

    func set(_ level: BrightnessLevel, for id: DisplayID) throws {
        if let failure { throw failure }
        commands.append(Command(level: level, id: id))
    }
}

@MainActor
final class FakeDimmer: SoftwareDimmer {
    var failure: PortFailure?
    var failures: [DisplayID: PortFailure] = [:]
    var log: EventLog?
    private(set) var commands: [Command] = []

    func apply(_ level: BrightnessLevel, to id: DisplayID) throws {
        log?.record("dim")
        if let failure { throw failure }
        if let failure = failures[id] { throw failure }
        commands.append(Command(level: level, id: id))
    }
}

@MainActor
final class FakeDimmingMemory: DimmingMemory {
    private var levels: [DisplayID: BrightnessLevel]
    private(set) var remembered: [Command] = []

    init(_ levels: [DisplayID: BrightnessLevel] = [:]) {
        self.levels = levels
    }

    func level(for id: DisplayID) -> BrightnessLevel? { levels[id] }

    func remember(_ level: BrightnessLevel, for id: DisplayID) {
        levels[id] = level
        remembered.append(Command(level: level, id: id))
    }
}

@MainActor
final class FakeBrightnessClaims: BrightnessClaims {
    private var claims: [DisplayID: BrightnessClaim] = [:]

    func claim(for id: DisplayID) -> BrightnessClaim? { claims[id] }

    func remember(_ claim: BrightnessClaim, for id: DisplayID) { claims[id] = claim }

    func claimedDisplayIDs() -> [DisplayID] { claims.keys.sorted { $0.rawValue < $1.rawValue } }
}

@MainActor
final class FakeDimmedDisplays: DimmedDisplays {
    var ids: [DisplayID]

    init(_ ids: [DisplayID] = []) {
        self.ids = ids
    }

    func displayIDs() -> [DisplayID] { ids }
}

@MainActor
final class FakeProber: DisplayProbing {
    var log: EventLog?
    private(set) var calls: [[DisplayID]] = []
    private(set) var isRunning = false
    private var isHolding = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    func holdProbes() { isHolding = true }

    func releaseProbes() {
        isHolding = false
        let released = waiting
        waiting = []
        released.forEach { $0.resume() }
    }

    func probe(_ ids: [DisplayID]) async {
        calls.append(ids)
        isRunning = true
        if isHolding {
            await withCheckedContinuation { waiting.append($0) }
        }
        log?.record("probe-end")
        isRunning = false
    }
}

@MainActor
final class FakeBrightnessWork: ScheduledBrightnessWork {
    let due: ContinuousClock.Instant
    let work: @MainActor () -> Void
    private(set) var isCancelled = false
    private(set) var hasFired = false

    init(due: ContinuousClock.Instant, work: @escaping @MainActor () -> Void) {
        self.due = due
        self.work = work
    }

    func cancel() { isCancelled = true }

    func fire() {
        guard !isCancelled, !hasFired else { return }
        hasFired = true
        work()
    }
}

@MainActor
final class FakeBrightnessScheduler: BrightnessScheduler {
    private(set) var now = ContinuousClock.now
    private(set) var scheduled: [FakeBrightnessWork] = []

    var pending: [FakeBrightnessWork] { scheduled.filter { !$0.isCancelled && !$0.hasFired } }

    func schedule(after: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledBrightnessWork {
        let item = FakeBrightnessWork(due: now.advanced(by: after), work: work)
        scheduled.append(item)
        return item
    }

    func advance(by duration: Duration) {
        let target = now.advanced(by: duration)
        while let next = pending.filter({ $0.due <= target }).min(by: { $0.due < $1.due }) {
            now = max(now, next.due)
            next.fire()
        }
        now = target
    }
}

@MainActor
@discardableResult
func waitUntil(timeout: Duration = .seconds(2), _ condition: @MainActor () -> Bool) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now + timeout
    while !condition() {
        guard clock.now < deadline else { return false }
        try? await Task.sleep(for: .milliseconds(10))
    }
    return true
}

@MainActor
final class FailureRecorder {
    private(set) var failures: [(id: DisplayID, error: Error)] = []

    func record(_ id: DisplayID, _ error: Error) { failures.append((id, error)) }
}

@MainActor
struct Setup {
    let hardware: FakeHardware
    let dimmer = FakeDimmer()
    let memory: FakeDimmingMemory
    let claims = FakeBrightnessClaims()
    let displays: FakeDimmedDisplays
    let prober = FakeProber()
    let scheduler = FakeBrightnessScheduler()
    let recorder = FailureRecorder()
    let log = EventLog()
    let adapter: BrightnessPanelAdapter

    init(
        controllable: Set<DisplayID> = [],
        throttled: Set<DisplayID>? = nil,
        levels: [DisplayID: BrightnessLevel] = [:],
        remembered: [DisplayID: BrightnessLevel] = [:],
        dimmed: [DisplayID] = []
    ) {
        hardware = FakeHardware(controllable: controllable, levels: levels)
        memory = FakeDimmingMemory(remembered)
        displays = FakeDimmedDisplays(dimmed)
        dimmer.log = log
        prober.log = log
        let scheduler = scheduler
        let throttledIDs = throttled ?? controllable
        adapter = BrightnessPanelAdapter(
            setBrightness: SetBrightness(hardware: hardware, dimmer: dimmer, memory: memory),
            currentBrightness: CurrentBrightness(hardware: hardware, memory: memory),
            hardware: hardware,
            dimmer: dimmer,
            memory: memory,
            reapply: ReapplyDimming(displays: displays, hardware: hardware, dimmer: dimmer, memory: memory),
            reapplyClaimedBrightness: ReapplyClaimedBrightness(hardware: hardware, claims: claims),
            prober: prober,
            scheduler: scheduler,
            shouldThrottle: { throttledIDs.contains($0) },
            now: { scheduler.now })
        let recorder = recorder
        adapter.onFailure = { recorder.record($0, $1) }
    }
}
