import Foundation
import SafetyNet

@MainActor
public final class WatchdogHelper {
    private let watchdog: Watchdog
    private let exitWatch: AppExitWatching
    private var watchedPID: pid_t?

    public init(watchdog: Watchdog, exitWatch: AppExitWatching) {
        self.watchdog = watchdog
        self.exitWatch = exitWatch
    }

    public func start() {
        watchdog.start()
        if let pid = watchdog.runningAppPID { watchExit(of: pid) }
    }

    public func beatReceived(pid: pid_t) {
        watchdog.heartbeatReceived()
        watchExit(of: pid)
    }

    private func watchExit(of pid: pid_t) {
        guard pid != watchedPID else { return }
        watchedPID = pid
        exitWatch.watch(pid: pid) { [weak self] in
            self?.appExited()
        }
    }

    private func appExited() {
        watchedPID = nil
        watchdog.appExited()
    }
}
