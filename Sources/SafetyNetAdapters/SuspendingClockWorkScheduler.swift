import SafetyNet

@MainActor
public final class SuspendingClockWorkScheduler: WorkScheduler {
    private final class TaskWork: ScheduledWork {
        private let task: Task<Void, Never>

        init(task: Task<Void, Never>) {
            self.task = task
        }

        func cancel() {
            task.cancel()
        }
    }

    public init() {}

    public func schedule(after delay: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledWork {
        TaskWork(task: Task { @MainActor in
            try? await Task.sleep(for: delay, clock: SuspendingClock())
            guard !Task.isCancelled else { return }
            work()
        })
    }
}
