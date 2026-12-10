import Foundation

@MainActor
public protocol DisplayRestorer {
    func restoreAll() throws
}

@MainActor
public protocol AppProcess {
    var isRunning: Bool { get }
    var runningPID: pid_t? { get }
}

@MainActor
public protocol ScheduledWork {
    func cancel()
}

@MainActor
public protocol WorkScheduler {
    func schedule(after: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledWork
}

@MainActor
public protocol HeartbeatChannel {
    func beat()
}
