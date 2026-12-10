import Foundation
@testable import SafetyNetAdapters
import Testing

private func spawn(_ path: String, _ arguments: [String]) throws -> Process {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: path)
    process.arguments = arguments
    try process.run()
    return process
}

private func stop(_ process: Process) {
    guard process.isRunning else { return }
    process.terminate()
}

@MainActor
@Suite struct ProcessExitWatchTests {
    final class Counter {
        var fires = 0
    }

    @Test func watchedProcessExitingFiresOnExitOnceWithinOneSecond() async throws {
        let child = try spawn("/bin/sleep", ["30"])
        defer { stop(child) }
        let counter = Counter()
        let watch = ProcessExitWatch()
        watch.watch(pid: child.processIdentifier) { counter.fires += 1 }

        let exitedAt = ContinuousClock.now
        child.terminate()
        let fired = await waitUntil(timeout: .seconds(3)) { counter.fires > 0 }
        let latency = ContinuousClock.now - exitedAt
        await pause(.milliseconds(300))

        #expect(fired)
        #expect(latency < .seconds(1))
        #expect(counter.fires == 1)
    }

    @Test func watchedProcessKilledWithSigkillFiresOnExitOnceWithinOneSecond() async throws {
        let child = try spawn("/bin/sleep", ["30"])
        defer { stop(child) }
        let counter = Counter()
        let watch = ProcessExitWatch()
        watch.watch(pid: child.processIdentifier) { counter.fires += 1 }

        let killedAt = ContinuousClock.now
        kill(child.processIdentifier, SIGKILL)
        let fired = await waitUntil(timeout: .seconds(3)) { counter.fires > 0 }
        let latency = ContinuousClock.now - killedAt
        await pause(.milliseconds(300))

        #expect(fired)
        #expect(latency < .seconds(1))
        #expect(counter.fires == 1)
    }

    @Test func processFinishingByItselfFiresOnExitOnce() async throws {
        let child = try spawn("/bin/sleep", ["0.3"])
        defer { stop(child) }
        let counter = Counter()
        let watch = ProcessExitWatch()

        watch.watch(pid: child.processIdentifier) { counter.fires += 1 }
        let fired = await waitUntil(timeout: .seconds(3)) { counter.fires > 0 }
        await pause(.milliseconds(300))

        #expect(fired)
        #expect(counter.fires == 1)
    }

    @Test func processStillRunningDoesNotFireOnExit() async throws {
        let child = try spawn("/bin/sleep", ["30"])
        defer { stop(child) }
        let counter = Counter()
        let watch = ProcessExitWatch()

        watch.watch(pid: child.processIdentifier) { counter.fires += 1 }
        await pause(.milliseconds(400))

        #expect(counter.fires == 0)
    }

    @Test func watchingAnAlreadyGonePidFiresOnExitPromptlyAndOnce() async throws {
        let child = try spawn("/usr/bin/true", [])
        child.waitUntilExit()
        let counter = Counter()
        let watch = ProcessExitWatch()

        let startedAt = ContinuousClock.now
        watch.watch(pid: child.processIdentifier) { counter.fires += 1 }
        let fired = await waitUntil(timeout: .seconds(3)) { counter.fires > 0 }
        let latency = ContinuousClock.now - startedAt
        await pause(.milliseconds(300))

        #expect(fired)
        #expect(latency < .seconds(1))
        #expect(counter.fires == 1)
    }

    @Test func watchingANewPidReplacesThePreviousWatch() async throws {
        let first = try spawn("/bin/sleep", ["30"])
        let second = try spawn("/bin/sleep", ["30"])
        defer {
            stop(first)
            stop(second)
        }
        let firstCounter = Counter()
        let secondCounter = Counter()
        let watch = ProcessExitWatch()
        watch.watch(pid: first.processIdentifier) { firstCounter.fires += 1 }
        watch.watch(pid: second.processIdentifier) { secondCounter.fires += 1 }

        first.terminate()
        await pause(.milliseconds(500))
        let secondFiredEarly = secondCounter.fires
        second.terminate()
        let secondFired = await waitUntil(timeout: .seconds(3)) { secondCounter.fires > 0 }
        await pause(.milliseconds(300))

        #expect(firstCounter.fires == 0)
        #expect(secondFiredEarly == 0)
        #expect(secondFired)
        #expect(secondCounter.fires == 1)
    }

    @Test func cancelledWatchNeverFires() async throws {
        let child = try spawn("/bin/sleep", ["30"])
        defer { stop(child) }
        let counter = Counter()
        let watch = ProcessExitWatch()
        watch.watch(pid: child.processIdentifier) { counter.fires += 1 }

        watch.cancel()
        child.terminate()
        await pause(.milliseconds(600))

        #expect(counter.fires == 0)
    }

    @Test func watchDroppedWithoutCancelNeverFiresOnExit() async throws {
        let child = try spawn("/bin/sleep", ["30"])
        defer { stop(child) }
        let counter = Counter()
        var watch: ProcessExitWatch? = ProcessExitWatch()
        watch?.watch(pid: child.processIdentifier) { counter.fires += 1 }

        watch = nil
        child.terminate()
        await pause(.milliseconds(600))

        #expect(counter.fires == 0)
    }

    @Test func cancelWithoutAnyWatchIsHarmless() {
        ProcessExitWatch().cancel()
    }
}
