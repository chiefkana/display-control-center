import DisplayPowerAdapters
import Foundation
import SafetyNet
import SafetyNetAdapters

let appBundleIdentifier = CrashSafeDisplayEnabler.suiteName
let appRequirement = CommandLine.arguments.contains("--accept-any-peer") ? nil : "identifier \"\(appBundleIdentifier)\""

let watchdog = Watchdog(
    restorer: EnablerDisplayRestorer(enabler: CrashSafeDisplayEnabler()),
    appProcess: BundleAppProcess(bundleIdentifier: appBundleIdentifier),
    scheduler: SuspendingClockWorkScheduler()
)
let helper = WatchdogHelper(watchdog: watchdog, exitWatch: ProcessExitWatch())
let heartbeatListener = HeartbeatListener(
    codeSigningRequirement: appRequirement,
    onBeat: { pid in helper.beatReceived(pid: pid) }
)
let listener = NSXPCListener(machServiceName: WatchdogService.machServiceName)
listener.delegate = heartbeatListener
listener.resume()

helper.start()
RunLoop.main.run()
