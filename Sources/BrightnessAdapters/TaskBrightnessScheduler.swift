import Brightness

@MainActor
public final class TaskBrightnessScheduler: BrightnessScheduler {
    private final class TaskWork: ScheduledBrightnessWork {
        private let task: Task<Void, Never>

        init(task: Task<Void, Never>) {
            self.task = task
        }

        func cancel() {
            task.cancel()
        }
    }

    public init() {}

    public func schedule(after: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledBrightnessWork {
        let task = Task { @MainActor in
            try? await Task.sleep(for: after)
            guard !Task.isCancelled else { return }
            work()
        }
        return TaskWork(task: task)
    }
}
