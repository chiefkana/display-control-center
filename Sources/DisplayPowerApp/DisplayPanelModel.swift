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
    public private(set) var isLaunchAtLoginEnabled = false
    public private(set) var launchAtLoginRevision = 0

    @ObservationIgnored private let launchAtLogin: LaunchAtLogin
    @ObservationIgnored private let watchdogRegistration: WatchdogRegistration
    @ObservationIgnored private let list: DisplayList
    @ObservationIgnored private let disable: DisableDisplay
    @ObservationIgnored private let enable: EnableDisplay
    @ObservationIgnored private let restoreAll: RestoreAllDisplays
    @ObservationIgnored private let handleChanged: HandleDisplaysChanged
    @ObservationIgnored private let scheduler: RetryScheduler
    @ObservationIgnored private var runningRetry: ScheduledRetry?
    @ObservationIgnored private var isAsleep = false

    public init(
        list: DisplayList, disable: DisableDisplay, enable: EnableDisplay, restoreAll: RestoreAllDisplays,
        handleChanged: HandleDisplaysChanged, scheduler: RetryScheduler, launchAtLogin: LaunchAtLogin,
        watchdogRegistration: WatchdogRegistration
    ) {
        self.watchdogRegistration = watchdogRegistration
        self.launchAtLogin = launchAtLogin
        self.list = list
        self.disable = disable
        self.enable = enable
        self.restoreAll = restoreAll
        self.handleChanged = handleChanged
        self.scheduler = scheduler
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
        registerWatchdog()
    }

    public func quit() {
        cancelRetry()
        restoreEverything()
    }

    public func toggle(_ id: DisplayID) {
        guard let row = rows.first(where: { $0.id == id }), !row.isToggleLocked else { return }
        show(error: caughtError { try row.state == .enabled ? disable(id) : enable(id) })
        refresh()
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
        guard let failure else { return show(error: nil) }
        guard elapsed + Self.retryInterval <= Self.retryWindow else { return show(error: failure) }
        runningRetry = scheduler.schedule(after: Self.retryInterval) { [weak self] in
            self?.attemptChange(elapsed: elapsed + Self.retryInterval)
        }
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
        return DisplayRow(
            id: display.id, name: display.name, tag: display.kind == .main ? .main : .external,
            resolution: display.resolution, state: state,
            isToggleLocked: state == .enabled && !list.canDisable(display.id))
    }

    private func caughtError(from action: () throws -> Void) -> Error? {
        do { try action() } catch { return error }
        return nil
    }
}
