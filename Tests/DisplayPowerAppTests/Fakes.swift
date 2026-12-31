import Brightness
import DisplayKernel
import DisplayPower
import DisplayPowerApp
import Foundation

let main = ConnectedDisplay(
    id: DisplayID(1), name: "Built-in", kind: .main, resolution: Resolution(width: 3024, height: 1964),
    isInArrangement: true)
let dell = ConnectedDisplay(
    id: DisplayID(2), name: "Dell U2723QE", kind: .external, resolution: Resolution(width: 3840, height: 2160),
    isInArrangement: true)
let lg = ConnectedDisplay(
    id: DisplayID(3), name: "LG UltraFine", kind: .external, resolution: Resolution(width: 5120, height: 2880),
    isInArrangement: true)

extension ConnectedDisplay {
    var outOfArrangement: ConnectedDisplay {
        ConnectedDisplay(id: id, name: name, kind: kind, resolution: resolution, isInArrangement: false)
    }
}

final class FakeCatalog: DisplayCatalog {
    var displays: [ConnectedDisplay]

    init(_ displays: [ConnectedDisplay]) {
        self.displays = displays
    }

    func connectedDisplays() -> [ConnectedDisplay] { displays }
}

final class FakeMemory: DisabledDisplayMemory {
    var ids: [DisplayID]

    init(disabled ids: [DisplayID] = []) {
        self.ids = ids
    }

    func disabledIDs() -> [DisplayID] { ids }

    func remember(_ id: DisplayID) {
        forget(id)
        ids.append(id)
    }

    func forget(_ id: DisplayID) { ids.removeAll { $0 == id } }
}

struct SwitchFailure: Error, Equatable {}

final class EventLog {
    private(set) var events: [String] = []

    func record(_ event: String) { events.append(event) }

    func clear() { events = [] }
}

struct RegistrationFailure: LocalizedError {
    var errorDescription: String? { "Approve Screen Control in Login Items" }
}

@MainActor
final class FakeWatchdogRegistration: WatchdogRegistration {
    var isRegistered = false
    var failure: Error?
    private(set) var registerCount = 0
    private let log: EventLog

    init(log: EventLog) { self.log = log }

    func register() throws {
        registerCount += 1
        log.record("register")
        if let failure { throw failure }
        isRegistered = true
    }
}

final class FakePowerSwitch: DisplayPowerSwitch {
    var log: EventLog?
    var enabledIDs: [DisplayID] = []
    var disabledIDs: [DisplayID] = []
    var enableAttempts = 0
    var failingEnables = 0
    var failsDisable = false

    func enable(_ id: DisplayID) throws {
        enableAttempts += 1
        log?.record("enable")
        if failingEnables > 0 {
            failingEnables -= 1
            throw SwitchFailure()
        }
        enabledIDs.append(id)
    }

    func disable(_ id: DisplayID) throws {
        log?.record("disable")
        if failsDisable { throw SwitchFailure() }
        disabledIDs.append(id)
    }
}

@MainActor
final class ManualScheduler: RetryScheduler {
    private final class Item: ScheduledRetry {
        let due: Duration
        let work: @MainActor () -> Void
        var isCancelled = false

        init(due: Duration, work: @escaping @MainActor () -> Void) {
            self.due = due
            self.work = work
        }

        func cancel() { isCancelled = true }
    }

    private var now: Duration = .zero
    private var items: [Item] = []
    private(set) var scheduledCount = 0

    var pendingCount: Int { items.filter { !$0.isCancelled }.count }

    func schedule(after delay: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledRetry {
        let item = Item(due: now + delay, work: work)
        items.append(item)
        scheduledCount += 1
        return item
    }

    func advance(by elapsed: Duration) {
        let target = now + elapsed
        while let next = items.filter({ !$0.isCancelled && $0.due <= target }).min(by: { $0.due < $1.due }) {
            items.removeAll { $0 === next }
            now = next.due
            next.work()
        }
        now = target
    }
}

@MainActor
final class FakeLaunchAtLogin: LaunchAtLogin {
    var isEnabled = false
    var failsChange = false
    private(set) var requestedValues: [Bool] = []

    func setEnabled(_ enabled: Bool) throws {
        requestedValues.append(enabled)
        if failsChange { throw SwitchFailure() }
        isEnabled = enabled
    }
}

@MainActor
final class FakeBrightnessKeyService: BrightnessKeyService {
    var status: BrightnessKeyStatus
    var grantsOnRefresh = false
    var revokesOnRefresh = false
    private(set) var startCount = 0
    private(set) var refreshCount = 0
    private(set) var stopCount = 0
    private let log: EventLog

    init(status: BrightnessKeyStatus, log: EventLog) {
        self.status = status
        self.log = log
    }

    func start() {
        startCount += 1
        log.record("keys.start")
    }

    func refresh() {
        refreshCount += 1
        if grantsOnRefresh, status == .needsPermission {
            status = .running
        }
        if revokesOnRefresh, status == .running {
            status = .needsPermission
        }
    }

    func stop() {
        stopCount += 1
        log.record("keys.stop")
        status = .stopped
    }
}

@MainActor
final class FakeSpotlightRecovery: SpotlightRecovery {
    private(set) var recoverCount = 0
    private let log: EventLog

    init(log: EventLog) { self.log = log }

    func recoverIfOffScreen() {
        recoverCount += 1
        log.record("spotlight.recover")
    }
}

@MainActor
struct Setup {
    let catalog: FakeCatalog
    let memory: FakeMemory
    let powerSwitch = FakePowerSwitch()
    let scheduler = ManualScheduler()
    let launchAtLogin = FakeLaunchAtLogin()
    let log = EventLog()
    let brightness = FakePanelBrightness()
    let watchdogRegistration: FakeWatchdogRegistration
    let brightnessKeys: FakeBrightnessKeyService
    let spotlightRecovery: FakeSpotlightRecovery
    let model: DisplayPanelModel

    init(connected: [ConnectedDisplay] = [main], disabled: [DisplayID] = [], keysStatus: BrightnessKeyStatus = .running) {
        catalog = FakeCatalog(connected)
        watchdogRegistration = FakeWatchdogRegistration(log: log)
        brightnessKeys = FakeBrightnessKeyService(status: keysStatus, log: log)
        spotlightRecovery = FakeSpotlightRecovery(log: log)
        powerSwitch.log = log
        memory = FakeMemory(disabled: disabled)
        let list = DisplayList(catalog: catalog, memory: memory)
        model = DisplayPanelModel(
            list: list,
            disable: DisableDisplay(list: list, memory: memory, powerSwitch: powerSwitch),
            enable: EnableDisplay(memory: memory, powerSwitch: powerSwitch),
            restoreAll: RestoreAllDisplays(
                list: list, memory: memory, powerSwitch: powerSwitch, knownDisplayIDs: FakeKnownDisplayIDs()),
            handleChanged: HandleDisplaysChanged(list: list, memory: memory, powerSwitch: powerSwitch),
            scheduler: scheduler,
            launchAtLogin: launchAtLogin,
            watchdogRegistration: watchdogRegistration,
            brightness: brightness,
            brightnessKeys: brightnessKeys,
            spotlightRecovery: spotlightRecovery)
    }

    func row(_ id: DisplayID) -> DisplayRow? { model.rows.first { $0.id == id } }
}

final class FakeKnownDisplayIDs: KnownDisplayIDs {
    func knownIDs() -> [DisplayID] { [] }
}

struct BrightnessFailure: LocalizedError {
    var errorDescription: String? { "Brightness command failed" }
}

struct ReapplyFailure: LocalizedError {
    var errorDescription: String? { "Dimming could not be reapplied" }
}

struct ClaimReapplyFailure: LocalizedError {
    var errorDescription: String? { "Brightness claims could not be reapplied" }
}

@MainActor
final class FakePanelBrightness: PanelBrightness {
    struct Drag: Equatable {
        let level: BrightnessLevel
        let id: DisplayID
    }

    var onFailure: (@MainActor (DisplayID, Error) -> Void)?
    var readings: [DisplayID: BrightnessReading] = [:]
    var reapplyFailure: Error?
    var claimReapplyFailure: Error?
    var log: EventLog?
    var afterProbe: (@MainActor () -> Void)?
    private(set) var drags: [Drag] = []
    private(set) var reapplyCount = 0
    private(set) var reapplyClaimedCount = 0
    private(set) var probeCalls: [[DisplayID]] = []
    private(set) var activeProbes = 0
    private(set) var peakActiveProbes = 0
    private var isHolding = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    func holdProbes() { isHolding = true }

    func releaseProbes() {
        isHolding = false
        let released = waiting
        waiting = []
        released.forEach { $0.resume() }
    }

    func fail(_ id: DisplayID, with error: Error) { onFailure?(id, error) }

    func reading(for id: DisplayID) -> BrightnessReading {
        readings[id] ?? BrightnessReading(level: .full, mode: .hardware)
    }

    func drag(to level: BrightnessLevel, on id: DisplayID) {
        drags.append(Drag(level: level, id: id))
    }

    func reapplyDimming() throws {
        reapplyCount += 1
        log?.record("reapply")
        if let reapplyFailure { throw reapplyFailure }
    }

    func reapplyClaimedBrightness() throws {
        reapplyClaimedCount += 1
        log?.record("reapplyClaimed")
        if let claimReapplyFailure { throw claimReapplyFailure }
    }

    func probe(_ ids: [DisplayID]) async {
        probeCalls.append(ids)
        activeProbes += 1
        peakActiveProbes = max(peakActiveProbes, activeProbes)
        if isHolding {
            await withCheckedContinuation { waiting.append($0) }
        }
        afterProbe?()
        activeProbes -= 1
    }
}

@MainActor
func waitUntil(timeout: Duration = .seconds(2), _ condition: @MainActor () -> Bool) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now + timeout
    while !condition() {
        guard clock.now < deadline else { return false }
        try? await Task.sleep(for: .milliseconds(10))
    }
    return true
}

func pause(_ duration: Duration) async {
    try? await Task.sleep(for: duration)
}
