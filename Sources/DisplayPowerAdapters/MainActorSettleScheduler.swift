@MainActor
final class MainActorSettleScheduler: SettleScheduler {
    private final class SleepingWork: ScheduledWork {
        var task: Task<Void, Never>?
        func cancel() { task?.cancel() }
    }

    func schedule(after delay: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledWork {
        let sleeping = SleepingWork()
        sleeping.task = Task { @MainActor in
            guard (try? await Task.sleep(for: delay)) != nil else { return }
            guard !Task.isCancelled else { return }
            work()
        }
        return sleeping
    }
}
