import DisplayPowerAdapters
import Foundation
import SafetyNet
import SafetyNetAdapters

let watchdog = Watchdog(
    restorer: EnablerDisplayRestorer(enabler: CrashSafeDisplayEnabler()),
    appProcess: BundleAppProcess(bundleIdentifier: CrashSafeDisplayEnabler.suiteName),
    scheduler: SuspendingClockWorkScheduler()
)
let helper = WatchdogHelper(watchdog: watchdog, exitWatch: ProcessExitWatch())
let heartbeatListener = HeartbeatListener { pid in helper.beatReceived(pid: pid) }
let listener = NSXPCListener(machServiceName: WatchdogService.machServiceName)
listener.delegate = heartbeatListener
listener.resume()

helper.start()
RunLoop.main.run()
