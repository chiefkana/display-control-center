import Brightness
import DisplayKernel
import DisplayPower
import Testing
@testable import DisplayPowerApp

@MainActor
@Test func launchRunsTheClaimedBrightnessRuleOnlyAfterTheProbeFinishes() async {
    let setup = Setup(connected: [main, dell])
    setup.brightness.holdProbes()

    setup.model.launch()
    #expect(await waitUntil { setup.brightness.activeProbes == 1 })
    #expect(setup.brightness.reapplyClaimedCount == 0)

    setup.brightness.releaseProbes()

    #expect(await waitUntil { setup.brightness.reapplyClaimedCount == 1 })
}

@MainActor
@Test func aMacWithOnlyItsMainDisplayStillRunsTheClaimedBrightnessRule() async {
    let setup = Setup(connected: [main])

    setup.model.launch()

    #expect(await waitUntil { setup.brightness.reapplyClaimedCount == 1 })
}

@MainActor
@Test func everyProbeCycleRunsTheClaimedBrightnessRuleOnce() async {
    let setup = Setup(connected: [main, dell])

    setup.model.launch()
    #expect(await waitUntil { setup.brightness.reapplyClaimedCount == 1 })

    setup.model.displaysChanged()

    #expect(await waitUntil { setup.brightness.reapplyClaimedCount == 2 })
}

@MainActor
@Test func wakingRunsTheClaimedBrightnessRuleOnce() async {
    let setup = Setup(connected: [main, dell])

    setup.model.willSleep()
    setup.model.didWake()

    #expect(await waitUntil { setup.brightness.reapplyClaimedCount == 1 })
}

@MainActor
@Test func enablingADisplayRunsTheClaimedBrightnessRuleOnce() async {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.model.refresh()
    setup.catalog.displays = [main, dell]

    setup.model.toggle(dell.id)

    #expect(await waitUntil { setup.brightness.reapplyClaimedCount == 1 })
}

@MainActor
@Test func theClaimedBrightnessRuleIsNotReappliedWhileAsleep() async {
    let setup = Setup(connected: [main, dell])

    setup.model.willSleep()
    setup.model.displaysChanged()
    await pause(.milliseconds(100))

    #expect(setup.brightness.reapplyClaimedCount == 0)
}

@MainActor
@Test func aProbeThatFinishesWhileAsleepDoesNotRunTheClaimedBrightnessRule() async {
    let setup = Setup(connected: [main, dell])
    setup.brightness.holdProbes()
    setup.model.launch()
    #expect(await waitUntil { setup.brightness.activeProbes == 1 })

    setup.model.willSleep()
    setup.brightness.releaseProbes()
    await pause(.milliseconds(100))

    #expect(setup.brightness.reapplyClaimedCount == 0)

    setup.model.didWake()

    #expect(await waitUntil { setup.brightness.reapplyClaimedCount == 1 })
}

@MainActor
@Test func aProbeThatFinishesAfterQuitDoesNotRunTheClaimedBrightnessRule() async {
    let setup = Setup(connected: [main, dell])
    setup.brightness.holdProbes()
    setup.model.launch()
    #expect(await waitUntil { setup.brightness.activeProbes == 1 })

    setup.model.toggle(dell.id)
    #expect(!setup.memory.disabledIDs().isEmpty)
    setup.model.quit()
    setup.brightness.releaseProbes()
    await pause(.milliseconds(100))

    #expect(setup.brightness.reapplyClaimedCount == 0)
    #expect(setup.brightnessKeys.stopCount == 1)
    #expect(setup.model.brightnessKeysStatus == .stopped)
    #expect(setup.memory.disabledIDs().isEmpty)
}

@MainActor
@Test func theClaimedBrightnessRuleNeverRunsWithoutAProbeCycle() async {
    let setup = Setup(connected: [main, dell])
    setup.model.refresh()

    setup.model.setBrightness(0.5, for: dell.id)
    setup.model.refreshBrightnessKeys()
    setup.model.refresh()
    await pause(.milliseconds(100))

    #expect(setup.brightness.reapplyClaimedCount == 0)
    #expect(setup.scheduler.scheduledCount == 0)
}

@MainActor
@Test func aFailedClaimedBrightnessReapplyShowsInTheErrorMessage() async {
    let setup = Setup(connected: [main])
    setup.brightness.claimReapplyFailure = ClaimReapplyFailure()

    setup.model.launch()

    #expect(await waitUntil { setup.model.errorMessage == ClaimReapplyFailure().errorDescription })
}

@MainActor
@Test func aFailedClaimedBrightnessReapplyDoesNotReplaceAnExistingErrorMessage() async {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.powerSwitch.failingEnables = 1
    setup.brightness.claimReapplyFailure = ClaimReapplyFailure()

    setup.model.launch()
    #expect(await waitUntil { setup.brightness.reapplyClaimedCount == 1 })

    #expect(setup.model.errorMessage != nil)
    #expect(setup.model.errorMessage != ClaimReapplyFailure().errorDescription)
}
