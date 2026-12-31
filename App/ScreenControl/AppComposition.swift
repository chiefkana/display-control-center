import AppKit
import Brightness
import BrightnessAdapters
import BrightnessKeys
import BrightnessKeysAdapters
import BrightnessPanel
import CoreGraphics
import DisplayKernel
import DisplayPower
import DisplayPowerAdapters
import DisplayPowerApp
import SafetyNet
import SafetyNetAdapters

@MainActor
private struct BrightnessParts {
    let adapter: BrightnessPanelAdapter
    let set: SetBrightness
    let current: CurrentBrightness
    let restoreDimming: RestoreDimming
    let releaseHardwareBrightness: ReleaseHardwareBrightness
}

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
    private let releaseHardwareBrightness: ReleaseHardwareBrightness
    private var isShutDown = false
    private lazy var quitHooks = QuitHooks { [weak self] in self?.shutdown() }

    private init() {
        let memory = InMemoryDisabledDisplayMemory()
        let powerSwitch = SkyLightPowerSwitch()
        let list = DisplayList(catalog: SystemDisplayCatalog(), memory: memory)
        let brightness = Self.makeBrightness(list: list)
        let keys = Self.makeBrightnessKeys(list: list, brightness: brightness)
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
            brightness: brightness.adapter,
            brightnessKeys: keys,
            spotlightRecovery: SpotlightRecoveryGlue(controller: SpotlightRecoveryController()))
        restoreDimming = brightness.restoreDimming
        releaseHardwareBrightness = brightness.releaseHardwareBrightness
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
        observeActivation()
        observeAccessibilityChanges()
    }

    func shutdown() {
        guard !isShutDown else { return }
        isShutDown = true
        heartbeat.stop()
        heartbeatChannel.invalidate()
        model.quit()
        // Quit comes first so a dimming failure can never delay re-enabling displays.
        restoreDimming()
        releaseHardwareBrightness()
    }

    private static func makeBrightness(list: DisplayList) -> BrightnessParts {
        let relay = BrightnessFailureRelay()
        let main = DisplayServicesBrightness(isMainDisplay: { CGDisplayIsBuiltin($0.rawValue) != 0 })
        let ddc = DDCBrightness(onWriteFailure: { id, error in relay.report(error, for: id) })
        let hardware = RoutedHardwareBrightness(main: main, external: ddc)
        let dimmer = GammaSoftwareDimmer()
        let memory = UserDefaultsDimmingMemory(defaults: .standard, key: DisplayIdentityKey().key(for:))
        let claims = UserDefaultsBrightnessClaims(defaults: .standard, key: DisplayIdentityKey().key(for:)) {
            list.entries().map(\.display.id)
        }
        let displays = EnabledDisplays(entries: { list.entries() })
        let claimed = ClaimedHardwareBrightness(hardware: hardware, claims: claims)
        let set = SetBrightness(hardware: claimed, dimmer: dimmer, memory: memory)
        let current = CurrentBrightness(hardware: claimed, memory: memory)
        let adapter = BrightnessPanelAdapter(
            setBrightness: set,
            currentBrightness: current,
            hardware: hardware,
            dimmer: dimmer,
            memory: memory,
            reapply: ReapplyDimming(displays: displays, hardware: hardware, dimmer: dimmer, memory: memory),
            reapplyClaimedBrightness: ReapplyClaimedBrightness(hardware: hardware, claims: claims),
            prober: DDCProber(ddc: ddc),
            scheduler: TaskBrightnessScheduler(),
            shouldThrottle: { ddc.isControllable($0) })
        relay.adapter = adapter
        return BrightnessParts(
            adapter: adapter, set: set, current: current,
            restoreDimming: RestoreDimming(displays: displays, hardware: hardware, dimmer: dimmer, memory: memory),
            releaseHardwareBrightness: ReleaseHardwareBrightness(hardware: hardware, claims: claims))
    }

    private static func makeBrightnessKeys(list: DisplayList, brightness: BrightnessParts) -> BrightnessKeysGlue {
        let handle = HandleBrightnessKey(
            cursor: ScreenCursorDisplays(),
            states: ListDisplayStates(entries: { list.entries() }),
            current: brightness.current,
            set: brightness.set,
            indicator: IndicatorPresenter(window: ScreenIndicatorWindowing(frames: ScreenDisplayFrames()), scheduler: TaskBrightnessScheduler()))
        let controller = BrightnessKeyTapController(
            permission: SystemAccessibilityPermission(),
            installer: CGEventTapInstaller(),
            handle: { handle($0) })
        return BrightnessKeysGlue(controller: controller)
    }

    private func installCrashHook() {
        let enabler = crashSafeEnabler
        enabler.prepare()
        CrashHook(installer: SigactionSignalInstaller(), restore: enabler.enableAll).install()
    }

    private func observeActivation() {
        let center = NotificationCenter.default
        let model = model
        center.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { model.refreshBrightnessKeys() }
        }
        center.addObserver(forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { model.refreshBrightnessKeys() }
        }
    }

    private func observeAccessibilityChanges() {
        let model = model
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("com.apple.accessibility.api"), object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated { model.refreshBrightnessKeys() }
        }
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
