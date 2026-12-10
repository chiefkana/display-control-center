@testable import Brightness

@MainActor
final class FakeBrightnessWork: ScheduledBrightnessWork {
    let due: ContinuousClock.Instant
    let work: @MainActor () -> Void
    private(set) var isCancelled = false
    private(set) var hasFired = false

    init(due: ContinuousClock.Instant, work: @escaping @MainActor () -> Void) {
        self.due = due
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
final class FakeBrightnessScheduler: BrightnessScheduler {
    private(set) var now = ContinuousClock.now
    private(set) var scheduled: [FakeBrightnessWork] = []

    var pending: [FakeBrightnessWork] { scheduled.filter { !$0.isCancelled && !$0.hasFired } }

    func schedule(after: Duration, _ work: @escaping @MainActor () -> Void) -> ScheduledBrightnessWork {
        let item = FakeBrightnessWork(due: now.advanced(by: after), work: work)
        scheduled.append(item)
        return item
    }

    func advance(by duration: Duration) {
        let target = now.advanced(by: duration)
        while let next = pending.filter({ $0.due <= target }).min(by: { $0.due < $1.due }) {
            now = max(now, next.due)
            next.fire()
        }
        now = target
    }
}
