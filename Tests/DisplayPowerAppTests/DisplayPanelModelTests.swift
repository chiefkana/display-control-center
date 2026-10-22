import DisplayKernel
import DisplayPower
import Testing
@testable import DisplayPowerApp

@MainActor
@Test func panelListsEveryConnectedDisplayWithNameTagResolutionAndState() {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])

    setup.model.refresh()

    #expect(setup.row(main.id)?.name == "Built-in")
    #expect(setup.row(main.id)?.tag == .main)
    #expect(setup.row(main.id)?.state == .enabled)
    #expect(setup.row(dell.id)?.tag == .external)
    #expect(setup.row(dell.id)?.resolution == dell.resolution)
    #expect(setup.row(dell.id)?.state == .disabled)
}

@MainActor
@Test func theToggleOfTheLastEnabledDisplayIsLocked() {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])

    setup.model.refresh()

    #expect(setup.row(main.id)?.isToggleLocked == true)
    #expect(setup.row(dell.id)?.isToggleLocked == false)
}

@MainActor
@Test func theTogglesAreUnlockedWhileTwoDisplaysAreEnabled() {
    let setup = Setup(connected: [main, dell])

    setup.model.refresh()

    #expect(setup.row(main.id)?.isToggleLocked == false)
    #expect(setup.row(dell.id)?.isToggleLocked == false)
}

@MainActor
@Test func pressingTheToggleOfAnEnabledDisplayDisablesIt() {
    let setup = Setup(connected: [main, dell])
    setup.model.refresh()

    setup.model.toggle(dell.id)

    #expect(setup.powerSwitch.disabledIDs == [dell.id])
    #expect(setup.row(dell.id)?.state == .disabled)
}

@MainActor
@Test func pressingTheToggleOfADisabledDisplayEnablesIt() {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.model.refresh()

    setup.model.toggle(dell.id)

    #expect(setup.powerSwitch.enabledIDs == [dell.id])
}

@MainActor
@Test func pressingTheLockedToggleDisablesNothing() {
    let setup = Setup(connected: [main])
    setup.model.refresh()

    setup.model.toggle(main.id)

    #expect(setup.powerSwitch.disabledIDs.isEmpty)
}

@MainActor
@Test func aFailedDisableShowsAnErrorMessage() {
    let setup = Setup(connected: [main, dell])
    setup.powerSwitch.failsDisable = true
    setup.model.refresh()

    setup.model.toggle(dell.id)

    #expect(setup.model.errorMessage != nil)
}

@MainActor
@Test func launchEnablesADisplayLeftDisabled() {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])

    setup.model.launch()

    #expect(setup.powerSwitch.enabledIDs == [dell.id])
    #expect(setup.memory.disabledIDs().isEmpty)
    #expect(setup.powerSwitch.disabledIDs.isEmpty)
}

@MainActor
@Test func quitEnablesEveryDisabledDisplay() {
    let setup = Setup(connected: [main.outOfArrangement, dell.outOfArrangement, lg], disabled: [main.id, dell.id])

    setup.model.quit()

    #expect(Set(setup.powerSwitch.enabledIDs) == [main.id, dell.id])
    #expect(setup.memory.disabledIDs().isEmpty)
}

@MainActor
@Test func aDisplayChangeIsHandledAndTheRowsAreRefreshed() {
    let setup = Setup(connected: [main, dell.outOfArrangement])
    setup.model.refresh()
    setup.catalog.displays = [main, dell.outOfArrangement, lg]

    setup.model.displaysChanged()

    #expect(setup.powerSwitch.enabledIDs == [dell.id])
    #expect(setup.row(lg.id) != nil)
}

@MainActor
@Test func aFailedChangeIsRetriedEvery250msUntilItSucceeds() {
    let setup = Setup(connected: [main, dell.outOfArrangement])
    setup.powerSwitch.failingEnables = 3

    setup.model.displaysChanged()
    setup.scheduler.advance(by: .milliseconds(250))
    #expect(setup.powerSwitch.enableAttempts == 2)
    setup.scheduler.advance(by: .milliseconds(250))
    setup.scheduler.advance(by: .milliseconds(250))

    #expect(setup.powerSwitch.enableAttempts == 4)
    #expect(setup.powerSwitch.enabledIDs == [dell.id])
    #expect(setup.model.errorMessage == nil)
}

@MainActor
@Test func noFurtherRetryIsScheduledAfterTheChangeSucceeds() {
    let setup = Setup(connected: [main, dell.outOfArrangement])
    setup.powerSwitch.failingEnables = 1

    setup.model.displaysChanged()
    setup.scheduler.advance(by: .milliseconds(250))
    let scheduledAtSuccess = setup.scheduler.scheduledCount
    setup.scheduler.advance(by: .seconds(20))

    #expect(setup.scheduler.pendingCount == 0)
    #expect(setup.scheduler.scheduledCount == scheduledAtSuccess)
    #expect(setup.powerSwitch.enableAttempts == 2)
}

@MainActor
@Test func theRetryGivesUpAfter10SecondsAndShowsTheError() {
    let setup = Setup(connected: [main, dell.outOfArrangement])
    setup.powerSwitch.failingEnables = .max

    setup.model.displaysChanged()
    setup.scheduler.advance(by: .seconds(10))
    #expect(setup.powerSwitch.enableAttempts == 41)
    setup.scheduler.advance(by: .seconds(10))

    #expect(setup.powerSwitch.enableAttempts == 41)
    #expect(setup.scheduler.pendingCount == 0)
    #expect(setup.model.errorMessage != nil)
}

@MainActor
@Test func aRowThatCouldNotBeEnabledKeepsItsEnableButton() {
    let setup = Setup(connected: [main, dell.outOfArrangement])
    setup.powerSwitch.failingEnables = .max

    setup.model.displaysChanged()
    setup.scheduler.advance(by: .seconds(10))
    setup.powerSwitch.failingEnables = 0
    setup.model.toggle(dell.id)

    #expect(setup.row(dell.id)?.state == .disabled)
    #expect(setup.powerSwitch.enabledIDs == [dell.id])
}

@MainActor
@Test func noRetryOrTimerRunsWhileIdle() {
    let setup = Setup(connected: [main, dell])

    setup.model.launch()
    setup.model.displaysChanged()
    setup.scheduler.advance(by: .seconds(30))

    #expect(setup.scheduler.scheduledCount == 0)
}

@MainActor
@Test func displayChangesBetweenWillSleepAndDidWakeAreIgnored() {
    let setup = Setup(connected: [main.outOfArrangement, dell.outOfArrangement])

    setup.model.willSleep()
    setup.model.displaysChanged()
    setup.scheduler.advance(by: .seconds(10))

    #expect(setup.powerSwitch.enableAttempts == 0)
    #expect(setup.scheduler.scheduledCount == 0)
}

@MainActor
@Test func wakingHandlesTheDisplayChangeOnce() {
    let setup = Setup(connected: [main, dell.outOfArrangement])

    setup.model.willSleep()
    setup.model.displaysChanged()
    setup.model.didWake()
    setup.scheduler.advance(by: .seconds(1))

    #expect(setup.powerSwitch.enableAttempts == 1)
}

@MainActor
@Test func displayChangesAfterWakeAreHandledAgain() {
    let setup = Setup(connected: [main, dell.outOfArrangement])

    setup.model.willSleep()
    setup.model.didWake()
    #expect(setup.powerSwitch.enableAttempts == 1)
    setup.model.displaysChanged()

    #expect(setup.powerSwitch.enableAttempts == 2)
}

@MainActor
@Test func aNewDisplayChangeReplacesThePendingRetryWithExactlyOne() {
    let setup = Setup(connected: [main, dell.outOfArrangement])
    setup.powerSwitch.failingEnables = .max
    setup.model.displaysChanged()

    setup.model.displaysChanged()
    #expect(setup.scheduler.pendingCount == 1)
    let attemptsBeforeTick = setup.powerSwitch.enableAttempts
    setup.scheduler.advance(by: .milliseconds(250))

    #expect(setup.powerSwitch.enableAttempts == attemptsBeforeTick + 1)
    #expect(setup.scheduler.pendingCount == 1)
}

@MainActor
@Test func fallingAsleepCancelsThePendingRetry() {
    let setup = Setup(connected: [main, dell.outOfArrangement])
    setup.powerSwitch.failingEnables = .max
    setup.model.displaysChanged()
    let attemptsAtSleep = setup.powerSwitch.enableAttempts

    setup.model.willSleep()
    setup.scheduler.advance(by: .seconds(10))

    #expect(setup.scheduler.pendingCount == 0)
    #expect(setup.powerSwitch.enableAttempts == attemptsAtSleep)
}

@MainActor
@Test func quittingCancelsThePendingRetry() {
    let setup = Setup(connected: [main, dell.outOfArrangement])
    setup.powerSwitch.failingEnables = .max
    setup.model.displaysChanged()
    setup.model.quit()
    let attemptsAtQuit = setup.powerSwitch.enableAttempts

    setup.scheduler.advance(by: .seconds(10))

    #expect(setup.scheduler.pendingCount == 0)
    #expect(setup.powerSwitch.enableAttempts == attemptsAtQuit)
}

@MainActor
@Test func unpluggingAnEnabledDisplayRemovesItsRow() {
    let setup = Setup(connected: [main, dell])
    setup.model.refresh()
    setup.catalog.displays = [main]

    setup.model.displaysChanged()

    #expect(setup.row(dell.id) == nil)
    #expect(setup.row(main.id) != nil)
}

@MainActor
@Test func unpluggingADisabledDisplayRemovesItsRow() {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.model.refresh()
    setup.catalog.displays = [main]

    setup.model.displaysChanged()

    #expect(setup.row(dell.id) == nil)
    #expect(setup.memory.disabledIDs().isEmpty)
}
