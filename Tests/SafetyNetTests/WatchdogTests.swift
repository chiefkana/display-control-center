import Testing
@testable import SafetyNet

@MainActor
struct WatchdogTests {
    let restorer = FakeRestorer()
    let appProcess = FakeAppProcess(isRunning: true)
    let scheduler = FakeScheduler()

    func makeWatchdog() -> Watchdog {
        Watchdog(restorer: restorer, appProcess: appProcess, scheduler: scheduler)
    }

    @Test func silenceLimitIsTenSeconds() {
        #expect(Watchdog.silenceLimit == .seconds(10))
    }

    @Test func startRestoresAllDisplaysWhenAppIsNotRunning() {
        appProcess.isRunning = false
        makeWatchdog().start()
        #expect(restorer.restoreCount == 1)
        #expect(scheduler.pending.isEmpty)
    }

    @Test func startWithAppRunningRestoresNothingAndArmsTheSilenceTimer() {
        makeWatchdog().start()
        #expect(restorer.restoreCount == 0)
        #expect(scheduler.pending.count == 1)
        #expect(scheduler.scheduledDelays == [.seconds(10)])
    }

    @Test func appExitRestoresAllDisplaysAtOnce() {
        let watchdog = makeWatchdog()
        watchdog.start()
        watchdog.appExited()
        #expect(restorer.restoreCount == 1)
    }

    @Test func appExitCancelsThePendingSilenceTimer() {
        let watchdog = makeWatchdog()
        watchdog.start()
        #expect(scheduler.pending.count == 1)
        watchdog.appExited()
        #expect(scheduler.pending.isEmpty)
    }

    @Test func silenceTimerFiringAfterAppExitRestoresNothingMore() {
        let watchdog = makeWatchdog()
        watchdog.start()
        watchdog.appExited()
        scheduler.scheduled.forEach { $0.fire() }
        #expect(restorer.restoreCount == 1)
    }

    @Test func heartbeatArmsTheTenSecondSilenceTimer() {
        let watchdog = makeWatchdog()
        watchdog.heartbeatReceived()
        #expect(scheduler.pending.count == 1)
        #expect(scheduler.scheduledDelays == [.seconds(10)])
    }

    @Test func heartbeatReplacesThePreviousSilenceTimerSoOnlyOneIsPending() {
        let watchdog = makeWatchdog()
        watchdog.heartbeatReceived()
        watchdog.heartbeatReceived()
        watchdog.heartbeatReceived()
        #expect(scheduler.pending.count == 1)
        #expect(scheduler.scheduled.count == 3)
    }

    @Test func heartbeatRestoresNothingWhileTheAppKeepsBeating() {
        let watchdog = makeWatchdog()
        watchdog.start()
        watchdog.heartbeatReceived()
        watchdog.heartbeatReceived()
        #expect(scheduler.pending.count == 1)
        #expect(restorer.restoreCount == 0)
    }

    @Test func tenSecondsOfSilenceRestoresAllDisplays() {
        let watchdog = makeWatchdog()
        watchdog.heartbeatReceived()
        scheduler.firePending()
        #expect(restorer.restoreCount == 1)
    }

    @Test func replacedSilenceTimerDoesNotRestoreWhenItFires() {
        let watchdog = makeWatchdog()
        watchdog.heartbeatReceived()
        watchdog.heartbeatReceived()
        #expect(scheduler.scheduled.count == 2)
        scheduler.scheduled.first?.fire()
        #expect(restorer.restoreCount == 0)
    }

    @Test func heartbeatAfterARestoreArmsANewSilenceTimerForTheNewAppInstance() {
        let watchdog = makeWatchdog()
        watchdog.heartbeatReceived()
        scheduler.firePending()
        watchdog.heartbeatReceived()
        #expect(scheduler.pending.count == 1)
        scheduler.firePending()
        #expect(restorer.restoreCount == 2)
    }

    @Test func restoreFailureOnStartDoesNotThrowOrCrash() {
        appProcess.isRunning = false
        restorer.failure = RestoreFailure()
        makeWatchdog().start()
        #expect(restorer.restoreCount == 1)
    }

    @Test func restoreFailureOnAppExitStillCancelsTheSilenceTimer() {
        let watchdog = makeWatchdog()
        watchdog.start()
        restorer.failure = RestoreFailure()
        watchdog.appExited()
        #expect(restorer.restoreCount == 1)
        #expect(scheduler.pending.isEmpty)
    }

    @Test func restoreFailureOnSilenceDoesNotStopLaterHeartbeatsFromArming() {
        let watchdog = makeWatchdog()
        restorer.failure = RestoreFailure()
        watchdog.heartbeatReceived()
        scheduler.firePending()
        watchdog.heartbeatReceived()
        #expect(scheduler.pending.count == 1)
    }

    @Test func restoreCountAndTimerDelaysAcrossAMixedSequence() {
        let watchdog = makeWatchdog()
        watchdog.start()
        watchdog.heartbeatReceived()
        watchdog.appExited()
        watchdog.heartbeatReceived()
        scheduler.firePending()
        #expect(restorer.restoreCount == 2)
        #expect(scheduler.scheduledDelays.allSatisfy { $0 == Watchdog.silenceLimit })
    }
}
