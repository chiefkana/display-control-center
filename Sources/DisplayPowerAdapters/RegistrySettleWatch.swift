@MainActor
public protocol ScheduledWork {
    func cancel()
}

@MainActor
public protocol SettleScheduler {
    func schedule(after delay: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledWork
}

@MainActor
public final class RegistrySettleWatch {
    public static let sampleInterval: Duration = .milliseconds(250)
    public static let windowLength: Duration = .seconds(10)

    private static let maxReads = Int(windowLength / sampleInterval)

    private let readConnections: @MainActor () -> [RegistryConnection]
    private let scheduler: SettleScheduler
    private let handler: @MainActor () -> Void
    private var pending: ScheduledWork?
    private var previous: [RegistryConnection] = []
    private var readsLeft = 0
    private var hasChanged = false
    private var generation = 0

    public init(readConnections: @escaping @MainActor () -> [RegistryConnection], scheduler: SettleScheduler, handler: @escaping @MainActor () -> Void) {
        self.readConnections = readConnections
        self.scheduler = scheduler
        self.handler = handler
    }

    public func trigger() {
        cancel()
        previous = readConnections()
        readsLeft = Self.maxReads
        hasChanged = false
        scheduleNextRead()
    }

    public func cancel() {
        generation += 1
        pending?.cancel()
        pending = nil
    }

    private func scheduleNextRead() {
        let scheduledGeneration = generation
        pending = scheduler.schedule(after: Self.sampleInterval) { [weak self] in self?.sample(generation: scheduledGeneration) }
    }

    private func sample(generation scheduledGeneration: Int) {
        guard scheduledGeneration == generation else { return }
        pending = nil
        let current = readConnections()
        readsLeft -= 1
        let changed = current != previous
        previous = current
        if changed {
            hasChanged = true
            handler()
        }
        if readsLeft > 0 && (changed || !hasChanged) { scheduleNextRead() }
    }
}
