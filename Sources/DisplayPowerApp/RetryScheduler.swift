@MainActor
public protocol ScheduledRetry {
    func cancel()
}

@MainActor
public protocol RetryScheduler {
    func schedule(after delay: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledRetry
}
