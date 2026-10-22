import DisplayPowerApp

@MainActor
struct TaskRetryScheduler: RetryScheduler {
    func schedule(after delay: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledRetry {
        let task = Task { @MainActor in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            work()
        }
        return TaskRetry(task: task)
    }
}

@MainActor
private struct TaskRetry: ScheduledRetry {
    let task: Task<Void, Never>

    func cancel() {
        task.cancel()
    }
}
