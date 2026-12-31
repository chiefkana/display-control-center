import Brightness
import Foundation
import DisplayKernel
import DisplayPower
import Observation

@MainActor
@Observable
public final class DisplayPanelModel {
    public static let retryInterval: Duration = .milliseconds(250)
    public static let retryWindow: Duration = .seconds(10)

    public private(set) var rows: [DisplayRow] = []
    public private(set) var errorMessage: String?
    public private(set) var watchdogMessage: String?
    public private(set) var brightnessMessage: String?
    public private(set) var isLaunchAtLoginEnabled = false
    public private(set) var launchAtLoginRevision = 0
    public private(set) var brightnessKeysStatus: BrightnessKeyStatus = .stopped

    public var brightnessKeysMessage: String? {
        switch brightnessKeysStatus {
        case .needsPermission:
            "Brightness keys need Accessibility permission. Allow Display Control Center in System Settings > Privacy & Security > Accessibility."
                + " If it is already listed, switch it off and on again."
        case .failed:
            "Brightness keys could not start."
        case .stopped, .running:
            nil
        }
    }

    @ObservationIgnored private let brightnessKeys: BrightnessKeyService
    @ObservationIgnored private let spotlightRecovery: SpotlightRecovery
    @ObservationIgnored private let launchAtLogin: LaunchAtLogin
    @ObservationIgnored private let watchdogRegistration: WatchdogRegistration
    @ObservationIgnored private let list: DisplayList
    @ObservationIgnored private let disable: DisableDisplay
    @ObservationIgnored private let enable: EnableDisplay
    @ObservationIgnored private let restoreAll: RestoreAllDisplays
    @ObservationIgnored private let handleChanged: HandleDisplaysChanged
    @ObservationIgnored private let scheduler: RetryScheduler
    @ObservationIgnored private let brightness: PanelBrightness
    @ObservationIgnored private var runningRetry: ScheduledRetry?
    @ObservationIgnored private var isAsleep = false
    @ObservationIgnored private var hasQuit = false
    @ObservationIgnored private var probeTask: Task<Void, Never>?
    @ObservationIgnored private var pendingProbe: [DisplayID]?

    public init(
        list: DisplayList, disable: DisableDisplay, enable: EnableDisplay, restoreAll: RestoreAllDisplays,
        handleChanged: HandleDisplaysChanged, scheduler: RetryScheduler, launchAtLogin: LaunchAtLogin,
        watchdogRegistration: WatchdogRegistration, brightness: PanelBrightness, brightnessKeys: BrightnessKeyService,
        spotlightRecovery: SpotlightRecovery
    ) {
        self.brightnessKeys = brightnessKeys
        self.spotlightRecovery = spotlightRecovery
        self.brightness = brightness
        self.watchdogRegistration = watchdogRegistration
        self.launchAtLogin = launchAtLogin
        self.list = list
        self.disable = disable
        self.enable = enable
        self.restoreAll = restoreAll
        self.handleChanged = handleChanged
        self.scheduler = scheduler
        brightness.onFailure = { [weak self] _, error in
            self?.brightnessMessage = error.localizedDescription
        }
    }

    public func refresh() {
        rows = list.entries().map(makeRow)
        isLaunchAtLoginEnabled = launchAtLogin.isEnabled
    }

    public func setLaunchAtLogin(_ enabled: Bool) {
        show(error: caughtError { try launchAtLogin.setEnabled(enabled) })
        isLaunchAtLoginEnabled = launchAtLogin.isEnabled
        launchAtLoginRevision += 1
    }

    public func launch() {
        restoreEverything()
        reapplyDimming()
        registerWatchdog()
        requestProbe()
        brightnessKeys.start()
        mirrorBrightnessKeys()
    }

    public func refreshBrightnessKeys() {
        brightnessKeys.refresh()
        mirrorBrightnessKeys()
    }

    public func setBrightness(_ level: Double, for id: DisplayID) {
        guard let index = rows.firstIndex(where: { $0.id == id }), !rows[index].isBrightnessLocked else { return }
        let clamped = BrightnessLevel(level)
        brightnessMessage = nil
        rows[index] = rows[index].withBrightness(shownValue(clamped, mode: rows[index].brightnessMode))
        brightness.drag(to: clamped, on: id)
    }

    public func quit() {
        hasQuit = true
        cancelRetry()
        if brightnessKeysStatus != .stopped {
            brightnessKeys.stop()
        }
        mirrorBrightnessKeys()
        restoreEverything()
    }

    public func toggle(_ id: DisplayID) {
        guard let row = rows.first(where: { $0.id == id }), !row.isToggleLocked else { return }
        let isEnabling = row.state != .enabled
        let failure = caughtError { try isEnabling ? enable(id) : disable(id) }
        show(error: failure)
        if !isEnabling && failure == nil { spotlightRecovery.recoverIfOffScreen() }
        if isEnabling && failure == nil { reapplyDimming() }
        refresh()
        if isEnabling && failure == nil { requestProbe() }
    }

    public func displaysChanged() {
        guard !isAsleep else { return }
        cancelRetry()
        attemptChange(elapsed: .zero)
    }

    public func willSleep() {
        isAsleep = true
        cancelRetry()
    }

    public func didWake() {
        isAsleep = false
        displaysChanged()
    }

    private func mirrorBrightnessKeys() {
        brightnessKeysStatus = brightnessKeys.status
    }

    private func restoreEverything() {
        show(error: caughtError { try restoreAll() })
        refresh()
    }

    private func registerWatchdog() {
        guard !watchdogRegistration.isRegistered else {
            watchdogMessage = nil
            return
        }
        watchdogMessage = caughtError(from: watchdogRegistration.register)?.localizedDescription
    }

    private func attemptChange(elapsed: Duration) {
        let failure = caughtError { try handleChanged() }
        refresh()
        guard let failure else {
            show(error: nil)
            reapplyDimming()
            requestProbe()
            return
        }
        guard elapsed + Self.retryInterval <= Self.retryWindow else { return show(error: failure) }
        runningRetry = scheduler.schedule(after: Self.retryInterval) { [weak self] in
            self?.attemptChange(elapsed: elapsed + Self.retryInterval)
        }
    }

    private func shownValue(_ level: BrightnessLevel, mode: BrightnessMode) -> Double {
        mode == .softwareDimming ? max(level, .dimmingFloor).value : level.value
    }

    private func reapplyDimming() {
        guard let failure = caughtError(from: brightness.reapplyDimming), errorMessage == nil else { return }
        show(error: failure)
    }

    private func reapplyClaimedBrightness() {
        guard let failure = caughtError(from: brightness.reapplyClaimedBrightness), errorMessage == nil else { return }
        show(error: failure)
    }

    private func requestProbe() {
        pendingProbe = rows.filter { $0.tag == .external && $0.state == .enabled }.map(\.id)
        guard probeTask == nil else { return }
        probeTask = Task { [weak self] in await self?.runPendingProbes() }
    }

    private func runPendingProbes() async {
        while let ids = pendingProbe {
            pendingProbe = nil
            await brightness.probe(ids)
            refresh()
        }
        probeTask = nil
        guard !isAsleep, !hasQuit else { return }
        reapplyClaimedBrightness()
    }

    private func cancelRetry() {
        runningRetry?.cancel()
        runningRetry = nil
    }

    private func show(error: Error?) {
        errorMessage = error?.localizedDescription
    }

    private func makeRow(_ entry: DisplayEntry) -> DisplayRow {
        let display = entry.display
        let state: DisplayState = display.isInArrangement ? entry.state : .disabled
        let reading = brightness.reading(for: display.id)
        return DisplayRow(
            id: display.id, name: display.name, tag: display.kind == .main ? .main : .external,
            resolution: display.resolution, state: state,
            isToggleLocked: state == .enabled && !list.canDisable(display.id),
            brightness: reading.level.value, brightnessMode: reading.mode, isBrightnessLocked: state != .enabled)
    }

    private func caughtError(from action: () throws -> Void) -> Error? {
        do { try action() } catch { return error }
        return nil
    }
}
