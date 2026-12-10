import Testing
@testable import BrightnessAdapters

@MainActor
@Suite struct TaskBrightnessSchedulerTests {
    final class Counter {
        var runs = 0
    }

    @Test func uncancelledWorkRunsAfterItsDelay() async {
        let counter = Counter()
        _ = TaskBrightnessScheduler().schedule(after: .milliseconds(10)) { counter.runs += 1 }

        #expect(await waitUntil { counter.runs == 1 })
    }

    @Test func uncancelledWorkRunsExactlyOnce() async {
        let counter = Counter()
        _ = TaskBrightnessScheduler().schedule(after: .milliseconds(10)) { counter.runs += 1 }

        #expect(await waitUntil { counter.runs == 1 })
        try? await Task.sleep(for: .milliseconds(100))

        #expect(counter.runs == 1)
    }

    @Test func workDoesNotRunBeforeItsDelay() async {
        let counter = Counter()
        _ = TaskBrightnessScheduler().schedule(after: .milliseconds(300)) { counter.runs += 1 }

        try? await Task.sleep(for: .milliseconds(30))

        #expect(counter.runs == 0)
        #expect(await waitUntil { counter.runs == 1 })
    }

    @Test func cancelledWorkDoesNotRun() async {
        let counter = Counter()
        let work = TaskBrightnessScheduler().schedule(after: .milliseconds(30)) { counter.runs += 1 }

        work.cancel()
        try? await Task.sleep(for: .milliseconds(150))

        #expect(counter.runs == 0)
    }

    @Test func cancellingOneWorkLeavesAnotherRunning() async {
        let counter = Counter()
        let scheduler = TaskBrightnessScheduler()
        let cancelled = scheduler.schedule(after: .milliseconds(30)) { counter.runs += 10 }
        _ = scheduler.schedule(after: .milliseconds(30)) { counter.runs += 1 }

        cancelled.cancel()

        #expect(await waitUntil { counter.runs == 1 })
    }
}
