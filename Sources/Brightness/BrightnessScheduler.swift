@MainActor
public protocol ScheduledBrightnessWork {
    func cancel()
}

@MainActor
public protocol BrightnessScheduler {
    func schedule(after: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledBrightnessWork
}
