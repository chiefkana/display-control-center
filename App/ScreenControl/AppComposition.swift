import AppKit
import DisplayPower
import DisplayPowerAdapters
import DisplayPowerApp

@MainActor
final class AppComposition {
    static let shared = AppComposition()

    let model: DisplayPanelModel
    let mainWindow: MainWindow
    private let changeEvents: DisplayChangeEvents
    private let quitHooks: QuitHooks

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
            launchAtLogin: SMAppServiceLaunchAtLogin())
        self.model = model
        mainWindow = MainWindow(model: model)
        changeEvents = DisplayChangeEvents { model.displaysChanged() }
        quitHooks = QuitHooks { model.quit() }
    }

    func start() {
        quitHooks.install()
        model.launch()
        changeEvents.start()
        observeSleep()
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
