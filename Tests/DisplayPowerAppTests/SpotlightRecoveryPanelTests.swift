import DisplayPower
import Testing
@testable import DisplayPowerApp

@MainActor
@Test func disablingAnEnabledDisplayRunsSpotlightRecoveryAfterThePowerSwitch() {
    let setup = Setup(connected: [main, dell])
    setup.model.refresh()

    setup.model.toggle(dell.id)

    #expect(setup.spotlightRecovery.recoverCount == 1)
    #expect(setup.log.events == ["disable", "spotlight.recover"])
    #expect(setup.scheduler.scheduledCount == 0)
}

@MainActor
@Test func enablingADisabledDisplayDoesNotRunSpotlightRecovery() {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.model.refresh()

    setup.model.toggle(dell.id)

    #expect(setup.spotlightRecovery.recoverCount == 0)
}

@MainActor
@Test func aFailedDisableDoesNotRunSpotlightRecovery() {
    let setup = Setup(connected: [main, dell])
    setup.powerSwitch.failsDisable = true
    setup.model.refresh()

    setup.model.toggle(dell.id)

    #expect(setup.spotlightRecovery.recoverCount == 0)
}

@MainActor
@Test func togglingTheLastEnabledDisplayDoesNotRunSpotlightRecovery() {
    let setup = Setup(connected: [main])
    setup.model.refresh()

    setup.model.toggle(main.id)

    #expect(setup.spotlightRecovery.recoverCount == 0)
}

@MainActor
@Test func launchQuitRefreshAndDisplaysChangedDoNotRunSpotlightRecoveryOrScheduleWork() {
    let setup = Setup(connected: [main, dell])

    setup.model.launch()
    setup.model.refresh()
    setup.model.displaysChanged()
    setup.model.quit()

    #expect(setup.spotlightRecovery.recoverCount == 0)
    #expect(setup.scheduler.scheduledCount == 0)
}
