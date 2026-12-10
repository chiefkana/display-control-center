import Foundation
import SafetyNet
@testable import SafetyNetAdapters
import Testing

@MainActor
@Suite struct WatchdogHelperTests {
    private let appPID: pid_t = 4_242
    private let relaunchedPID: pid_t = 5_151

    @Test func startWithAppNotRunningEnablesEveryDisplay() {
        let rig = HelperRig(appRunning: false)

        rig.helper.start()

        #expect(rig.restorer.restoreCount == 1)
    }

    @Test func startWithAppRunningRestoresNothingAndArmsTheSilenceTimer() {
        let rig = HelperRig(appRunning: true)

        rig.helper.start()

        #expect(rig.restorer.restoreCount == 0)
        #expect(rig.scheduler.pending.map(\.delay) == [Watchdog.silenceLimit])
    }

    @Test func startWithAppRunningWatchesItsPidAndArmsTheSilenceTimer() {
        let rig = HelperRig(appRunning: true, runningPID: appPID)

        rig.helper.start()

        #expect(rig.exitWatch.watchedPIDs == [appPID])
        #expect(rig.scheduler.pending.map(\.delay) == [Watchdog.silenceLimit])
    }

    @Test func runningAppExitingBeforeAnyBeatEnablesEveryDisplayOnce() {
        let rig = HelperRig(appRunning: true, runningPID: appPID)
        rig.helper.start()

        rig.exitWatch.simulateExit()

        #expect(rig.restorer.restoreCount == 1)
        #expect(rig.scheduler.pending.isEmpty)
    }

    @Test func beatFromTheAlreadyWatchedPidStartsNoSecondWatch() {
        let rig = HelperRig(appRunning: true, runningPID: appPID)
        rig.helper.start()

        rig.helper.beatReceived(pid: appPID)

        #expect(rig.exitWatch.watchedPIDs == [appPID])
    }

    @Test func startWithAppNotRunningWatchesNothing() {
        let rig = HelperRig(appRunning: false)

        rig.helper.start()

        #expect(rig.exitWatch.watchedPIDs.isEmpty)
    }

    @Test func firstBeatWatchesTheSendersPid() {
        let rig = HelperRig(appRunning: true)
        rig.helper.start()

        rig.helper.beatReceived(pid: appPID)

        #expect(rig.exitWatch.watchedPIDs == [appPID])
    }

    @Test func beatRearmsTheSilenceTimerForTenSeconds() {
        let rig = HelperRig(appRunning: true)
        rig.helper.start()
        let armedAtStart = rig.scheduler.pending

        rig.helper.beatReceived(pid: appPID)

        let startTimerWasCancelled = armedAtStart.allSatisfy { $0.isCancelled }
        #expect(startTimerWasCancelled)
        #expect(rig.scheduler.pending.map(\.delay) == [Watchdog.silenceLimit])
    }

    @Test func silenceAfterTheLastBeatEnablesEveryDisplay() {
        let rig = HelperRig(appRunning: true)
        rig.helper.start()
        rig.helper.beatReceived(pid: appPID)

        rig.scheduler.pending.forEach { $0.fire() }

        #expect(rig.restorer.restoreCount == 1)
    }

    @Test func beatsFromTheSamePidKeepOneExitWatch() {
        let rig = HelperRig(appRunning: true)
        rig.helper.start()

        (0..<3).forEach { _ in rig.helper.beatReceived(pid: appPID) }

        #expect(rig.exitWatch.watchedPIDs == [appPID])
    }

    @Test func beatFromARelaunchedAppWatchesTheNewPid() {
        let rig = HelperRig(appRunning: true)
        rig.helper.start()
        rig.helper.beatReceived(pid: appPID)

        rig.helper.beatReceived(pid: relaunchedPID)

        #expect(rig.exitWatch.watchedPIDs == [appPID, relaunchedPID])
    }

    @Test func watchedAppExitingEnablesEveryDisplayOnce() {
        let rig = HelperRig(appRunning: true)
        rig.helper.start()
        rig.helper.beatReceived(pid: appPID)

        rig.exitWatch.simulateExit()

        #expect(rig.restorer.restoreCount == 1)
    }

    @Test func appExitStopsTheSilenceTimer() {
        let rig = HelperRig(appRunning: true)
        rig.helper.start()
        rig.helper.beatReceived(pid: appPID)

        rig.exitWatch.simulateExit()

        #expect(rig.scheduler.pending.isEmpty)
    }

    @Test func beatsDoNotEnableAnyDisplay() {
        let rig = HelperRig(appRunning: true)
        rig.helper.start()

        rig.helper.beatReceived(pid: appPID)
        rig.helper.beatReceived(pid: appPID)

        #expect(rig.restorer.restoreCount == 0)
    }

    @Test func beatAfterTheAppExitedFromANewPidWatchesTheNewPid() {
        let rig = HelperRig(appRunning: true)
        rig.helper.start()
        rig.helper.beatReceived(pid: appPID)
        rig.exitWatch.simulateExit()

        rig.helper.beatReceived(pid: relaunchedPID)

        #expect(rig.exitWatch.watchedPIDs == [appPID, relaunchedPID])
        #expect(rig.scheduler.pending.map(\.delay) == [Watchdog.silenceLimit])
    }

    @Test func secondExitAfterRecoveryEnablesEveryDisplayAgain() {
        let rig = HelperRig(appRunning: true)
        rig.helper.start()
        rig.helper.beatReceived(pid: appPID)
        rig.exitWatch.simulateExit()
        rig.helper.beatReceived(pid: relaunchedPID)

        rig.exitWatch.simulateExit()

        #expect(rig.restorer.restoreCount == 2)
    }
}
