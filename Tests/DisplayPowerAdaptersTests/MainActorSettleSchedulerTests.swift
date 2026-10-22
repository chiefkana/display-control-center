@testable import DisplayPowerAdapters
import Testing

@MainActor
@Suite struct MainActorSettleSchedulerTests {
    final class Flag {
        var didRun = false
    }

    @Test func cancelledWorkDoesNotRun() async throws {
        let flag = Flag()
        let work = MainActorSettleScheduler().schedule(after: .milliseconds(10)) { flag.didRun = true }

        work.cancel()
        try await Task.sleep(for: .milliseconds(50))

        #expect(!flag.didRun)
    }

    @Test func uncancelledWorkRunsAfterItsDelay() async throws {
        let flag = Flag()
        _ = MainActorSettleScheduler().schedule(after: .milliseconds(10)) { flag.didRun = true }

        try await Task.sleep(for: .milliseconds(300))

        #expect(flag.didRun)
    }
}
