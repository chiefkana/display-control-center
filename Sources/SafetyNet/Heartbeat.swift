@MainActor
public final class Heartbeat {
    public static let interval: Duration = .seconds(2)

    private let channel: HeartbeatChannel
    private let scheduler: WorkScheduler
    private var nextBeat: ScheduledWork?

    public init(channel: HeartbeatChannel, scheduler: WorkScheduler) {
        self.channel = channel
        self.scheduler = scheduler
    }

    public func start() {
        guard nextBeat == nil else { return }
        beatAndScheduleNext()
    }

    public func stop() {
        nextBeat?.cancel()
        nextBeat = nil
    }

    private func beatAndScheduleNext() {
        channel.beat()
        nextBeat = scheduler.schedule(after: Self.interval) { [weak self] in
            self?.beatAndScheduleNext()
        }
    }
}
