import AppKit
import DisplayPower
import DisplayPowerAdapters
import DisplayPowerApp
import SafetyNet
import SafetyNetAdapters

@MainActor
final class AppComposition {
    static let shared = AppComposition()

    let model: DisplayPanelModel
    let mainWindow: MainWindow
    private let changeEvents: DisplayChangeEvents
    private let heartbeatChannel: XPCHeartbeatChannel
    private let heartbeat: Heartbeat
    private let crashSafeEnabler = CrashSafeDisplayEnabler()
    private var isShutDown = false
    private lazy var quitHooks = QuitHooks { [weak self] in self?.shutdown() }

    private init() {
        let memory = InMemoryDisabledDisplayMemory()
        let powerSwitch = SkyLightPowerSwitch()
        let list = DisplayList(catalog: SystemDisplayCatalog(), memory: memory)
        let model = DisplayPanelModel(
            list: list,
            disable: DisableDisplay(list: list, memory: memory, powerSwitch: powerSwitch),
            enable: EnableDisplay(memory: memory, powerSwitch: powerSwitch),
            restoreAll: RestoreAllDisplays(
                list: list, memory: memory, powerSwitch: powerSwitch, knownDisplayIDs: KnownDisplayRecordIDs()),
            handleChanged: HandleDisplaysChanged(list: list, memory: memory, powerSwitch: powerSwitch),
            scheduler: TaskRetryScheduler(),
            launchAtLogin: SMAppServiceLaunchAtLogin(),
            watchdogRegistration: SMAppServiceWatchdogRegistration())
        self.model = model
        mainWindow = MainWindow(model: model)
        changeEvents = DisplayChangeEvents { model.displaysChanged() }
        let channel = XPCHeartbeatChannel(machServiceName: WatchdogService.machServiceName)
        let heartbeat = Heartbeat(channel: channel, scheduler: SuspendingClockWorkScheduler())
        heartbeatChannel = channel
        self.heartbeat = heartbeat
    }

    func start() {
        quitHooks.install()
        installCrashHook()
        model.launch()
        heartbeat.start()
        changeEvents.start()
        observeSleep()
    }

    func shutdown() {
        guard !isShutDown else { return }
        isShutDown = true
        heartbeat.stop()
        heartbeatChannel.invalidate()
        model.quit()
    }

    private func installCrashHook() {
        let enabler = crashSafeEnabler
        enabler.prepare()
        CrashHook(installer: SigactionSignalInstaller(), restore: enabler.enableAll).install()
    }

    private func observeSleep() {
        let center = NSWorkspace.shared.notificationCenter
        let model = model
        center.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { model.willSleep() }
        }
        center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { model.didWake() }
        }
    }
}
