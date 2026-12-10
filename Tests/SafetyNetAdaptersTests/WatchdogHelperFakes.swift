import Foundation
import SafetyNet
@testable import SafetyNetAdapters

@MainActor
final class HelperRestorer: DisplayRestorer {
    private(set) var restoreCount = 0

    func restoreAll() throws { restoreCount += 1 }
}

@MainActor
final class HelperAppProcess: AppProcess {
    var isRunning: Bool
    var runningPID: pid_t?

    init(isRunning: Bool, runningPID: pid_t?) {
        self.isRunning = isRunning
        self.runningPID = runningPID
    }
}

@MainActor
final class HelperScheduledWork: ScheduledWork {
    let delay: Duration
    let work: @MainActor () -> Void
    private(set) var isCancelled = false
    private(set) var hasFired = false

    init(delay: Duration, work: @escaping @MainActor () -> Void) {
        self.delay = delay
        self.work = work
    }

    func cancel() { isCancelled = true }

    func fire() {
        guard !isCancelled, !hasFired else { return }
        hasFired = true
        work()
    }
}

@MainActor
final class HelperScheduler: WorkScheduler {
    private(set) var scheduled: [HelperScheduledWork] = []

    var pending: [HelperScheduledWork] { scheduled.filter { !$0.isCancelled && !$0.hasFired } }

    func schedule(after: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledWork {
        let item = HelperScheduledWork(delay: after, work: work)
        scheduled.append(item)
        return item
    }
}

@MainActor
final class RecordingExitWatch: AppExitWatching {
    private(set) var watchedPIDs: [pid_t] = []
    private var onExit: (@MainActor () -> Void)?

    func watch(pid: pid_t, onExit: @escaping @MainActor () -> Void) {
        watchedPIDs.append(pid)
        self.onExit = onExit
    }

    func simulateExit() {
        let fire = onExit
        onExit = nil
        fire?()
    }
}

@MainActor
struct HelperRig {
    let restorer = HelperRestorer()
    let appProcess: HelperAppProcess
    let scheduler = HelperScheduler()
    let exitWatch = RecordingExitWatch()
    let helper: WatchdogHelper

    init(appRunning: Bool, runningPID: pid_t? = nil) {
        appProcess = HelperAppProcess(isRunning: appRunning, runningPID: runningPID)
        let watchdog = Watchdog(restorer: restorer, appProcess: appProcess, scheduler: scheduler)
        helper = WatchdogHelper(watchdog: watchdog, exitWatch: exitWatch)
    }
}
