import Foundation
@testable import SafetyNet

struct RestoreFailure: Error {}

@MainActor
final class FakeRestorer: DisplayRestorer {
    var restoreCount = 0
    var failure: Error?

    func restoreAll() throws {
        restoreCount += 1
        if let failure { throw failure }
    }
}

@MainActor
final class FakeAppProcess: AppProcess {
    var isRunning: Bool
    var runningPID: pid_t?
    init(isRunning: Bool, runningPID: pid_t? = nil) {
        self.isRunning = isRunning
        self.runningPID = runningPID
    }
}

@MainActor
final class FakeChannel: HeartbeatChannel {
    var beatCount = 0
    func beat() { beatCount += 1 }
}

@MainActor
final class FakeScheduledWork: ScheduledWork {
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
final class FakeScheduler: WorkScheduler {
    private(set) var scheduled: [FakeScheduledWork] = []

    var scheduledDelays: [Duration] { scheduled.map(\.delay) }
    var pending: [FakeScheduledWork] { scheduled.filter { !$0.isCancelled && !$0.hasFired } }

    func schedule(after: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledWork {
        let item = FakeScheduledWork(delay: after, work: work)
        scheduled.append(item)
        return item
    }

    func firePending() {
        pending.last?.fire()
    }
}
