import AppKit
import Brightness
import BrightnessAdapters
import BrightnessPanel
import CoreGraphics
import DisplayKernel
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
    private let restoreDimming: RestoreDimming
    private var isShutDown = false
    private lazy var quitHooks = QuitHooks { [weak self] in self?.shutdown() }

    private init() {
        let memory = InMemoryDisabledDisplayMemory()
        let powerSwitch = SkyLightPowerSwitch()
        let list = DisplayList(catalog: SystemDisplayCatalog(), memory: memory)
        let brightness = Self.makeBrightness(list: list)
        let model = DisplayPanelModel(
            list: list,
            disable: DisableDisplay(list: list, memory: memory, powerSwitch: powerSwitch),
            enable: EnableDisplay(memory: memory, powerSwitch: powerSwitch),
            restoreAll: RestoreAllDisplays(
                list: list, memory: memory, powerSwitch: powerSwitch, knownDisplayIDs: KnownDisplayRecordIDs()),
            handleChanged: HandleDisplaysChanged(list: list, memory: memory, powerSwitch: powerSwitch),
            scheduler: TaskRetryScheduler(),
            launchAtLogin: SMAppServiceLaunchAtLogin(),
            watchdogRegistration: SMAppServiceWatchdogRegistration(),
            brightness: brightness.adapter)
        restoreDimming = brightness.restoreDimming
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
        // Quit comes first so a dimming failure can never delay re-enabling displays.
        restoreDimming()
    }

    private static func makeBrightness(list: DisplayList) -> (adapter: BrightnessPanelAdapter, restoreDimming: RestoreDimming) {
        let relay = BrightnessFailureRelay()
        let main = DisplayServicesBrightness(isMainDisplay: { CGDisplayIsBuiltin($0.rawValue) != 0 })
        let ddc = DDCBrightness(onWriteFailure: { id, error in relay.report(error, for: id) })
        let hardware = RoutedHardwareBrightness(main: main, external: ddc)
        let dimmer = GammaSoftwareDimmer()
        let memory = UserDefaultsDimmingMemory(defaults: .standard, key: DisplayIdentityKey().key(for:))
        let displays = EnabledDisplays(entries: { list.entries() })
        let adapter = BrightnessPanelAdapter(
            setBrightness: SetBrightness(hardware: hardware, dimmer: dimmer, memory: memory),
            currentBrightness: CurrentBrightness(hardware: hardware, memory: memory),
            hardware: hardware,
            dimmer: dimmer,
            memory: memory,
            reapply: ReapplyDimming(displays: displays, hardware: hardware, dimmer: dimmer, memory: memory),
            prober: DDCProber(ddc: ddc),
            scheduler: TaskBrightnessScheduler())
        relay.adapter = adapter
        return (adapter, RestoreDimming(displays: displays, hardware: hardware, dimmer: dimmer, memory: memory))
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
