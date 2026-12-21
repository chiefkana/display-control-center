import Brightness
import DisplayKernel
import DisplayPower
import Testing
@testable import DisplayPowerApp

private let softwareDimmed = BrightnessReading(level: BrightnessLevel(0.4), mode: .softwareDimming)
private let hardwareHalf = BrightnessReading(level: BrightnessLevel(0.5), mode: .hardware)

@MainActor
@Test func aRowShowsTheBrightnessLevelOfItsReading() {
    let setup = Setup(connected: [main, dell])
    setup.brightness.readings[dell.id] = hardwareHalf

    setup.model.refresh()

    #expect(setup.row(dell.id)?.brightness == 0.5)
    #expect(setup.row(dell.id)?.brightnessMode == .hardware)
}

@MainActor
@Test func aDisplayWithoutADimmedReadingShowsFullBrightness() {
    let setup = Setup(connected: [main])

    setup.model.refresh()

    #expect(setup.row(main.id)?.brightness == 1)
}

@MainActor
@Test func aSoftwareDimmedReadingMarksTheRowAsSoftwareDimmed() {
    let setup = Setup(connected: [main, dell])
    setup.brightness.readings[dell.id] = softwareDimmed

    setup.model.refresh()

    #expect(setup.row(dell.id)?.brightnessMode == .softwareDimming)
    #expect(setup.row(dell.id)?.brightness == 0.4)
    #expect(setup.row(dell.id)?.isSoftwareDimmed == true)
}

@MainActor
@Test func aHardwareReadingDoesNotMarkTheRowAsSoftwareDimmed() {
    let setup = Setup(connected: [main, dell])
    setup.brightness.readings[dell.id] = hardwareHalf

    setup.model.refresh()

    #expect(setup.row(dell.id)?.isSoftwareDimmed == false)
}

@MainActor
@Test func dragStartsAtTheBrightnessLevelOnAnEnabledDisplay() {
    let setup = Setup(connected: [main, dell])
    setup.model.refresh()

    setup.model.setBrightness(0.3, for: dell.id)

    #expect(setup.brightness.drags == [.init(level: BrightnessLevel(0.3), id: dell.id)])
}

@MainActor
@Test func theRowFollowsTheSliderImmediately() {
    let setup = Setup(connected: [main, dell])
    setup.model.refresh()

    setup.model.setBrightness(0.3, for: dell.id)

    #expect(setup.row(dell.id)?.brightness == 0.3)
}

@MainActor
@Test func aBrightnessAboveOneIsClampedToFull() {
    let setup = Setup(connected: [main, dell])
    setup.model.refresh()

    setup.model.setBrightness(1.7, for: dell.id)

    #expect(setup.brightness.drags == [.init(level: .full, id: dell.id)])
    #expect(setup.row(dell.id)?.brightness == 1)
}

@MainActor
@Test func aNegativeBrightnessIsClampedToZero() {
    let setup = Setup(connected: [main, dell])
    setup.model.refresh()

    setup.model.setBrightness(-0.5, for: dell.id)

    #expect(setup.brightness.drags == [.init(level: BrightnessLevel(0), id: dell.id)])
    #expect(setup.row(dell.id)?.brightness == 0)
}

@MainActor
@Test func aNotANumberBrightnessIsTreatedAsZero() {
    let setup = Setup(connected: [main, dell])
    setup.model.refresh()

    setup.model.setBrightness(.nan, for: dell.id)

    #expect(setup.brightness.drags == [.init(level: BrightnessLevel(0), id: dell.id)])
}

@MainActor
@Test func draggingOneDisplayLeavesTheOthersRowAlone() {
    let setup = Setup(connected: [main, dell])
    setup.brightness.readings[main.id] = hardwareHalf
    setup.model.refresh()

    setup.model.setBrightness(0.2, for: dell.id)

    #expect(setup.row(main.id)?.brightness == 0.5)
}

@MainActor
@Test func aDisabledDisplayCannotHaveItsBrightnessChanged() {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.brightness.readings[dell.id] = hardwareHalf
    setup.model.refresh()

    setup.model.setBrightness(0.9, for: dell.id)

    #expect(setup.brightness.drags.isEmpty)
    #expect(setup.row(dell.id)?.brightness == 0.5)
}

@MainActor
@Test func aDisabledDisplaysSliderIsLocked() {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])

    setup.model.refresh()

    #expect(setup.row(dell.id)?.isBrightnessLocked == true)
}

@MainActor
@Test func anEnabledDisplaysSliderIsNotLocked() {
    let setup = Setup(connected: [main, dell])

    setup.model.refresh()

    #expect(setup.row(main.id)?.isBrightnessLocked == false)
    #expect(setup.row(dell.id)?.isBrightnessLocked == false)
}

@MainActor
@Test func aDisplayOutOfTheArrangementHasALockedSliderEvenWhenNotRememberedAsDisabled() {
    let setup = Setup(connected: [main, dell.outOfArrangement])

    setup.model.refresh()

    #expect(setup.row(dell.id)?.isBrightnessLocked == true)
}

@MainActor
@Test func aBrightnessChangeForAnUnknownDisplayDoesNothing() {
    let setup = Setup(connected: [main])
    setup.model.refresh()

    setup.model.setBrightness(0.5, for: lg.id)

    #expect(setup.brightness.drags.isEmpty)
}

@MainActor
@Test func aDisplayThatIsDisabledFromThePanelHasItsSliderLockedAfterwards() {
    let setup = Setup(connected: [main, dell])
    setup.model.refresh()

    setup.model.toggle(dell.id)

    #expect(setup.row(dell.id)?.isBrightnessLocked == true)
}

@MainActor
@Test func launchReappliesDimmingAfterRestoringTheDisplays() {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.brightness.log = setup.log

    setup.model.launch()

    #expect(setup.log.events.filter { !$0.hasPrefix("keys.") } == ["enable", "reapply", "register"])
    #expect(setup.log.events.last == "keys.start")
}

@MainActor
@Test func enablingADisplayFromThePanelReappliesDimmingAfterwards() {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.brightness.log = setup.log
    setup.model.refresh()

    setup.model.toggle(dell.id)

    #expect(setup.log.events == ["enable", "reapply"])
}

@MainActor
@Test func aFailedEnableDoesNotReapplyDimming() {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.powerSwitch.failingEnables = 1
    setup.model.refresh()

    setup.model.toggle(dell.id)

    #expect(setup.brightness.reapplyCount == 0)
}

@MainActor
@Test func aSuccessfulDisplayChangeReappliesDimmingOnce() {
    let setup = Setup(connected: [main, dell])

    setup.model.displaysChanged()

    #expect(setup.brightness.reapplyCount == 1)
}

@MainActor
@Test func wakingReappliesDimmingOnce() {
    let setup = Setup(connected: [main, dell])

    setup.model.willSleep()
    setup.model.didWake()

    #expect(setup.brightness.reapplyCount == 1)
}

@MainActor
@Test func dimmingIsNotReappliedWhileAsleep() {
    let setup = Setup(connected: [main, dell])

    setup.model.willSleep()
    setup.model.displaysChanged()

    #expect(setup.brightness.reapplyCount == 0)
}

@MainActor
@Test func aFailedDisplayChangeReappliesDimmingOnlyOnceTheRetrySucceeds() {
    let setup = Setup(connected: [main, dell.outOfArrangement])
    setup.powerSwitch.failingEnables = 1

    setup.model.displaysChanged()
    #expect(setup.brightness.reapplyCount == 0)
    setup.scheduler.advance(by: .milliseconds(250))

    #expect(setup.brightness.reapplyCount == 1)
}

@MainActor
@Test func aFailedReapplyAfterEnablingShowsTheErrorAndKeepsTheDisplayEnabled() {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.brightness.reapplyFailure = ReapplyFailure()
    setup.model.refresh()

    setup.model.toggle(dell.id)

    #expect(setup.model.errorMessage == ReapplyFailure().errorDescription)
    #expect(setup.powerSwitch.enabledIDs == [dell.id])
    #expect(setup.memory.disabledIDs().isEmpty)
}

@MainActor
@Test func aFailedReapplyAfterALaunchShowsTheErrorAndStillRegistersTheWatchdog() {
    let setup = Setup()
    setup.brightness.reapplyFailure = ReapplyFailure()

    setup.model.launch()

    #expect(setup.model.errorMessage == ReapplyFailure().errorDescription)
    #expect(setup.watchdogRegistration.registerCount == 1)
}

@MainActor
@Test func aFailedReapplyAfterADisplayChangeShowsTheError() {
    let setup = Setup(connected: [main, dell])
    setup.brightness.reapplyFailure = ReapplyFailure()

    setup.model.displaysChanged()

    #expect(setup.model.errorMessage == ReapplyFailure().errorDescription)
}

@MainActor
@Test func theRestoreErrorWinsOverAReapplyErrorAtLaunch() {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.powerSwitch.failingEnables = 1
    setup.brightness.reapplyFailure = ReapplyFailure()

    setup.model.launch()

    #expect(setup.model.errorMessage != nil)
    #expect(setup.model.errorMessage != ReapplyFailure().errorDescription)
}

@MainActor
@Test func launchProbesTheExternalDisplaysOnly() async {
    let setup = Setup(connected: [main, dell, lg])

    setup.model.launch()

    #expect(await waitUntil { setup.brightness.probeCalls.count == 1 })
    #expect(setup.brightness.probeCalls.first.map(Set.init) == [dell.id, lg.id])
}

@MainActor
@Test func aMacWithOnlyItsMainDisplayNeverProbesTheMainDisplay() async {
    let setup = Setup(connected: [main])

    setup.model.launch()
    await pause(.milliseconds(100))

    #expect(setup.brightness.probeCalls.allSatisfy { !$0.contains(main.id) })
}

@MainActor
@Test func wakingProbesTheExternalDisplays() async {
    let setup = Setup(connected: [main, dell])

    setup.model.willSleep()
    setup.model.didWake()

    #expect(await waitUntil { setup.brightness.probeCalls.count == 1 })
    #expect(setup.brightness.probeCalls.first == [dell.id])
}

@MainActor
@Test func aDisplayChangeProbesTheExternalDisplaysIncludingANewOne() async {
    let setup = Setup(connected: [main, dell])
    setup.model.refresh()
    setup.catalog.displays = [main, dell, lg]

    setup.model.displaysChanged()

    #expect(await waitUntil { setup.brightness.probeCalls.count == 1 })
    #expect(setup.brightness.probeCalls.first.map(Set.init) == [dell.id, lg.id])
}

@MainActor
@Test func nothingIsProbedWhileAsleep() async {
    let setup = Setup(connected: [main, dell])

    setup.model.willSleep()
    setup.model.displaysChanged()
    await pause(.milliseconds(100))

    #expect(setup.brightness.probeCalls.isEmpty)
}

@MainActor
@Test func launchDoesNotWaitForTheProbeToFinish() async {
    let setup = Setup(connected: [main, dell])
    setup.brightness.holdProbes()

    setup.model.launch()

    #expect(setup.watchdogRegistration.registerCount == 1)
    #expect(setup.row(dell.id) != nil)
    #expect(await waitUntil { setup.brightness.activeProbes == 1 })
    setup.brightness.releaseProbes()
}

@MainActor
@Test func rowsRefreshWhenTheProbeFinishes() async {
    let setup = Setup(connected: [main, dell])
    setup.brightness.afterProbe = { setup.brightness.readings[dell.id] = softwareDimmed }

    setup.model.launch()

    #expect(await waitUntil { setup.row(dell.id)?.isSoftwareDimmed == true })
    #expect(setup.row(dell.id)?.brightness == 0.4)
}

@MainActor
@Test func aProbeRequestedWhileAnotherIsRunningNeverRunsConcurrentlyWithIt() async {
    let setup = Setup(connected: [main, dell])
    setup.brightness.holdProbes()
    setup.model.launch()
    #expect(await waitUntil { setup.brightness.activeProbes == 1 })
    setup.catalog.displays = [main, dell, lg]

    setup.model.displaysChanged()
    await pause(.milliseconds(100))

    #expect(setup.brightness.peakActiveProbes == 1)
    #expect(setup.brightness.probeCalls.count == 1)
    setup.brightness.releaseProbes()
}

@MainActor
@Test func theLatestProbeRequestStillRunsAfterTheRunningOneFinishes() async {
    let setup = Setup(connected: [main, dell])
    setup.brightness.holdProbes()
    setup.model.launch()
    #expect(await waitUntil { setup.brightness.activeProbes == 1 })
    setup.catalog.displays = [main, dell, lg]
    setup.model.displaysChanged()

    setup.brightness.releaseProbes()

    #expect(await waitUntil { setup.brightness.probeCalls.last.map(Set.init) == [dell.id, lg.id] })
    #expect(setup.brightness.peakActiveProbes == 1)
}

@MainActor
@Test func aBrightnessFailureShowsInItsOwnMessageAndLeavesTheErrorMessageAlone() {
    let setup = Setup(connected: [main, dell])

    setup.brightness.fail(dell.id, with: BrightnessFailure())

    #expect(setup.model.brightnessMessage == BrightnessFailure().errorDescription)
    #expect(setup.model.errorMessage == nil)
}

@MainActor
@Test func aBrightnessFailureDoesNotReplaceAnExistingErrorMessage() {
    let setup = Setup(connected: [main, dell])
    setup.powerSwitch.failsDisable = true
    setup.model.refresh()
    setup.model.toggle(dell.id)
    let existing = setup.model.errorMessage

    setup.brightness.fail(dell.id, with: BrightnessFailure())

    #expect(existing != nil)
    #expect(setup.model.errorMessage == existing)
}

@MainActor
@Test func theBrightnessMessageSurvivesToggleSettingLaunchAtLoginAndRefresh() {
    let setup = Setup(connected: [main, dell])
    setup.model.refresh()
    setup.brightness.fail(dell.id, with: BrightnessFailure())

    setup.model.toggle(dell.id)
    setup.model.setLaunchAtLogin(true)
    setup.model.refresh()

    #expect(setup.model.brightnessMessage == BrightnessFailure().errorDescription)
}

@MainActor
@Test func theNextBrightnessChangeClearsTheBrightnessMessage() {
    let setup = Setup(connected: [main, dell])
    setup.model.refresh()
    setup.brightness.fail(dell.id, with: BrightnessFailure())

    setup.model.setBrightness(0.5, for: dell.id)

    #expect(setup.model.brightnessMessage == nil)
}

@MainActor
@Test func aNewModelHasNoBrightnessMessage() {
    #expect(Setup().model.brightnessMessage == nil)
}

@MainActor
@Test func brightnessWorkSchedulesNoTimers() async {
    let setup = Setup(connected: [main, dell, lg.outOfArrangement], disabled: [lg.id])
    setup.model.launch()
    setup.model.setBrightness(0.5, for: dell.id)
    setup.model.toggle(lg.id)
    setup.model.willSleep()
    setup.model.didWake()
    await pause(.milliseconds(100))

    setup.scheduler.advance(by: .seconds(30))

    #expect(setup.scheduler.scheduledCount == 0)
}

@MainActor
@Test func aSoftwareDimmedRowNeverShowsTheThumbBelowTheDimmingFloor() {
    let setup = Setup(connected: [main, dell])
    setup.brightness.readings[dell.id] = softwareDimmed
    setup.model.refresh()

    setup.model.setBrightness(0.02, for: dell.id)

    #expect(setup.row(dell.id)?.brightness == BrightnessLevel.dimmingFloor.value)
}

@MainActor
@Test func aSoftwareDimmedRowStillSendsTheRequestedLevelToThePort() {
    let setup = Setup(connected: [main, dell])
    setup.brightness.readings[dell.id] = softwareDimmed
    setup.model.refresh()

    setup.model.setBrightness(0.02, for: dell.id)

    #expect(setup.brightness.drags == [.init(level: BrightnessLevel(0.02), id: dell.id)])
}

@MainActor
@Test func aSoftwareDimmedRowAboveTheFloorShowsTheExactValue() {
    let setup = Setup(connected: [main, dell])
    setup.brightness.readings[dell.id] = softwareDimmed
    setup.model.refresh()

    setup.model.setBrightness(0.6, for: dell.id)

    #expect(setup.row(dell.id)?.brightness == 0.6)
}

@MainActor
@Test func aHardwareRowDraggedToZeroShowsZero() {
    let setup = Setup(connected: [main, dell])
    setup.brightness.readings[dell.id] = hardwareHalf
    setup.model.refresh()

    setup.model.setBrightness(0, for: dell.id)

    #expect(setup.row(dell.id)?.brightness == 0)
    #expect(setup.brightness.drags == [.init(level: BrightnessLevel(0), id: dell.id)])
}

@MainActor
@Test func anExternalDisplayOutOfTheArrangementIsNotProbed() async {
    let setup = Setup(connected: [main, dell.outOfArrangement, lg])

    setup.model.launch()

    #expect(await waitUntil { setup.brightness.probeCalls.count == 1 })
    #expect(setup.brightness.probeCalls.first == [lg.id])
}

@MainActor
@Test func aDisabledExternalDisplayIsNotProbedAtWake() async {
    let setup = Setup(connected: [main, dell.outOfArrangement, lg])

    setup.model.willSleep()
    setup.model.didWake()

    #expect(await waitUntil { setup.brightness.probeCalls.count == 1 })
    #expect(setup.brightness.probeCalls.first == [lg.id])
}

@MainActor
@Test func whenNoExternalDisplayIsEnabledNothingIsProbed() async {
    let setup = Setup(connected: [main, dell.outOfArrangement])

    setup.model.launch()
    await pause(.milliseconds(100))

    #expect(setup.brightness.probeCalls.allSatisfy { $0.isEmpty })
}

@MainActor
@Test func enablingADisabledExternalDisplayFromThePanelProbesIt() async {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.model.refresh()
    #expect(setup.brightness.probeCalls.isEmpty)
    setup.catalog.displays = [main, dell]

    setup.model.toggle(dell.id)

    #expect(await waitUntil { setup.brightness.probeCalls.count == 1 })
    #expect(setup.brightness.probeCalls.first == [dell.id])
}

@MainActor
@Test func aFailedEnableFromThePanelDoesNotProbeTheDisplay() async {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.powerSwitch.failingEnables = 1
    setup.model.refresh()

    setup.model.toggle(dell.id)
    await pause(.milliseconds(100))

    #expect(setup.brightness.probeCalls.isEmpty)
}
