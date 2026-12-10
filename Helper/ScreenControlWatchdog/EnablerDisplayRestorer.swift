import DisplayPowerAdapters
import SafetyNet

@MainActor
struct EnablerDisplayRestorer: DisplayRestorer {
    private let enabler: CrashSafeDisplayEnabler

    init(enabler: CrashSafeDisplayEnabler) {
        self.enabler = enabler
        enabler.prepare()
    }

    func restoreAll() throws {
        try enabler.enableAll()
    }
}
