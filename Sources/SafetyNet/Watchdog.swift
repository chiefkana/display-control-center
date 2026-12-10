import Foundation

@MainActor
public final class Watchdog {
    public static let silenceLimit: Duration = .seconds(10)

    private let restorer: DisplayRestorer
    private let appProcess: AppProcess
    private let scheduler: WorkScheduler
    private var silenceTimer: ScheduledWork?

    public init(restorer: DisplayRestorer, appProcess: AppProcess, scheduler: WorkScheduler) {
        self.restorer = restorer
        self.appProcess = appProcess
        self.scheduler = scheduler
    }

    public var runningAppPID: pid_t? { appProcess.runningPID }

    public func start() {
        if appProcess.isRunning {
            armSilenceTimer()
        } else {
            restoreAll()
        }
    }

    public func appExited() {
        cancelSilenceTimer()
        restoreAll()
    }

    public func heartbeatReceived() {
        armSilenceTimer()
    }

    private func armSilenceTimer() {
        cancelSilenceTimer()
        silenceTimer = scheduler.schedule(after: Self.silenceLimit) { [weak self] in
            self?.restoreAll()
        }
    }

    private func cancelSilenceTimer() {
        silenceTimer?.cancel()
        silenceTimer = nil
    }

    private func restoreAll() {
        try? restorer.restoreAll()
    }
}
