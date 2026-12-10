import SafetyNet
@testable import SafetyNetAdapters
import Testing

@MainActor
@Suite struct SuspendingClockWorkSchedulerTests {
    final class Counter {
        var runs = 0
    }

    @Test func cancelledWorkDoesNotRun() async {
        let counter = Counter()
        let work = SuspendingClockWorkScheduler().schedule(after: .milliseconds(50)) { counter.runs += 1 }

        work.cancel()
        await pause(.milliseconds(250))

        #expect(counter.runs == 0)
    }

    @Test func uncancelledWorkRunsOnceAfterItsDelay() async {
        let counter = Counter()
        let start = SuspendingClock.now
        var ranAfter: Duration?
        _ = SuspendingClockWorkScheduler().schedule(after: .milliseconds(50)) {
            counter.runs += 1
            ranAfter = SuspendingClock.now - start
        }

        let ran = await waitUntil { counter.runs > 0 }
        await pause(.milliseconds(150))

        #expect(ran)
        #expect(counter.runs == 1)
        #expect((ranAfter ?? .zero) >= .milliseconds(45))
    }

    @Test func workDoesNotRunBeforeItsDelayElapses() async {
        let counter = Counter()
        _ = SuspendingClockWorkScheduler().schedule(after: .milliseconds(300)) { counter.runs += 1 }

        await pause(.milliseconds(100))

        #expect(counter.runs == 0)
    }

    @Test func cancellingOneWorkLeavesOtherScheduledWorkRunning() async {
        let scheduler = SuspendingClockWorkScheduler()
        let cancelled = Counter()
        let kept = Counter()
        let first = scheduler.schedule(after: .milliseconds(50)) { cancelled.runs += 1 }
        _ = scheduler.schedule(after: .milliseconds(50)) { kept.runs += 1 }

        first.cancel()
        let keptRan = await waitUntil { kept.runs > 0 }

        #expect(keptRan)
        #expect(cancelled.runs == 0)
    }

    @Test func cancellingAfterTheWorkRanIsHarmless() async {
        let counter = Counter()
        let work = SuspendingClockWorkScheduler().schedule(after: .milliseconds(50)) { counter.runs += 1 }

        let ran = await waitUntil { counter.runs > 0 }
        work.cancel()
        await pause(.milliseconds(100))

        #expect(ran)
        #expect(counter.runs == 1)
    }
}
