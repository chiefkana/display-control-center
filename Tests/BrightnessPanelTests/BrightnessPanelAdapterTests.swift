import Brightness
import DisplayKernel
import Testing
@testable import BrightnessPanel

@MainActor
@Test func readingOfAHardwareDisplayComesFromItsHardwareLevel() {
    let setup = Setup(controllable: [dell], levels: [dell: BrightnessLevel(0.7)])

    let reading = setup.adapter.reading(for: dell)

    #expect(reading == BrightnessReading(level: BrightnessLevel(0.7), mode: .hardware))
}

@MainActor
@Test func readingOfADisplayWithoutHardwareControlComesFromTheDimmingMemory() {
    let setup = Setup(remembered: [dell: BrightnessLevel(0.4)])

    let reading = setup.adapter.reading(for: dell)

    #expect(reading == BrightnessReading(level: BrightnessLevel(0.4), mode: .softwareDimming))
}

@MainActor
@Test func theFirstDragOfABurstIsSentAtOnce() {
    let setup = Setup(controllable: [dell])

    setup.adapter.drag(to: BrightnessLevel(0.2), on: dell)

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.2), id: dell)])
}

@MainActor
@Test func aBurstSendsTheLatestValueOnceFiftyMillisecondsAfterTheFirst() {
    let setup = Setup(controllable: [dell])

    setup.adapter.drag(to: BrightnessLevel(0.2), on: dell)
    setup.adapter.drag(to: BrightnessLevel(0.5), on: dell)
    setup.adapter.drag(to: BrightnessLevel(0.8), on: dell)
    setup.scheduler.advance(by: .milliseconds(49))
    #expect(setup.hardware.commands.count == 1)
    setup.scheduler.advance(by: .milliseconds(1))

    #expect(setup.hardware.commands == [
        Command(level: BrightnessLevel(0.2), id: dell),
        Command(level: BrightnessLevel(0.8), id: dell),
    ])
}

@MainActor
@Test func dragsOnTwoDisplaysAreThrottledSeparately() {
    let setup = Setup(controllable: [dell, lg])

    setup.adapter.drag(to: BrightnessLevel(0.2), on: dell)
    setup.adapter.drag(to: BrightnessLevel(0.3), on: lg)

    #expect(setup.hardware.commands.map(\.id) == [dell, lg])
}

@MainActor
@Test func aDragOnASoftwareDimmedDisplayIsDimmedAndRemembered() {
    let setup = Setup()

    setup.adapter.drag(to: BrightnessLevel(0.5), on: dell)

    #expect(setup.dimmer.commands == [Command(level: BrightnessLevel(0.5), id: dell)])
    #expect(setup.memory.remembered == [Command(level: BrightnessLevel(0.5), id: dell)])
}

@MainActor
@Test func aFailingBrightnessCommandIsReportedWithTheDisplayAndTheError() {
    let setup = Setup(controllable: [dell])
    setup.hardware.failure = PortFailure()

    setup.adapter.drag(to: BrightnessLevel(0.5), on: dell)

    #expect(setup.recorder.failures.map(\.id) == [dell])
    #expect(setup.recorder.failures.first?.error as? PortFailure == PortFailure())
}

@MainActor
@Test func aFailingDimmerIsReportedAsAFailureToo() {
    let setup = Setup()
    setup.dimmer.failure = PortFailure()

    setup.adapter.drag(to: BrightnessLevel(0.5), on: dell)

    #expect(setup.recorder.failures.map(\.id) == [dell])
}

@MainActor
@Test func aFailingTrailingSendIsReportedWhenItFires() {
    let setup = Setup(controllable: [dell])
    setup.adapter.drag(to: BrightnessLevel(0.2), on: dell)
    setup.hardware.failure = PortFailure()
    setup.adapter.drag(to: BrightnessLevel(0.8), on: dell)
    #expect(setup.recorder.failures.isEmpty)

    setup.scheduler.advance(by: .milliseconds(50))

    #expect(setup.recorder.failures.map(\.id) == [dell])
}

@MainActor
@Test func aSuccessfulDragReportsNoFailure() {
    let setup = Setup(controllable: [dell])

    setup.adapter.drag(to: BrightnessLevel(0.5), on: dell)

    #expect(setup.recorder.failures.isEmpty)
}

@MainActor
@Test func reapplyingDimmingReappliesTheRememberedLevelOfAListedDisplay() throws {
    let setup = Setup(remembered: [dell: BrightnessLevel(0.4)], dimmed: [dell])

    try setup.adapter.reapplyDimming()

    #expect(setup.dimmer.commands == [Command(level: BrightnessLevel(0.4), id: dell)])
}

@MainActor
@Test func reapplyingDimmingPropagatesTheReapplyError() {
    let setup = Setup(remembered: [dell: BrightnessLevel(0.4)], dimmed: [dell])
    setup.dimmer.failure = PortFailure()

    #expect(throws: PortFailure()) {
        try setup.adapter.reapplyDimming()
    }
}

@MainActor
@Test func reapplyingClaimedBrightnessCommandsTheClaimedDisplayItsAppLevel() throws {
    let setup = Setup(levels: [dell: BrightnessLevel(0.4)])
    setup.claims.remember(BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)), for: dell)

    try setup.adapter.reapplyClaimedBrightness()

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.7), id: dell)])
}

@MainActor
@Test func reapplyingClaimedBrightnessPropagatesTheReapplyError() {
    let setup = Setup(levels: [dell: BrightnessLevel(0.4)])
    setup.claims.remember(BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)), for: dell)
    setup.hardware.failure = PortFailure()

    #expect(throws: PortFailure()) {
        try setup.adapter.reapplyClaimedBrightness()
    }
}

@MainActor
@Test func reportingAFailureForwardsItToOnFailure() {
    let setup = Setup()

    setup.adapter.reportFailure(PortFailure(), for: lg)

    #expect(setup.recorder.failures.map(\.id) == [lg])
    #expect(setup.recorder.failures.first?.error as? PortFailure == PortFailure())
}

@MainActor
@Test func reportingAFailureWithoutAHandlerDoesNothing() {
    let setup = Setup()
    setup.adapter.onFailure = nil

    setup.adapter.reportFailure(PortFailure(), for: lg)

    #expect(setup.recorder.failures.isEmpty)
}

@MainActor
@Test func probingAsksTheProberForExactlyTheGivenDisplays() async {
    let setup = Setup()

    await setup.adapter.probe([dell, lg])

    #expect(setup.prober.calls == [[dell, lg]])
}

@MainActor
@Test func aDisplayThatBecameHardwareControllableHasItsSoftwareDimmingCleared() async {
    let setup = Setup(controllable: [dell], remembered: [dell: BrightnessLevel(0.4)])

    await setup.adapter.probe([dell])

    #expect(setup.dimmer.commands == [Command(level: .full, id: dell)])
    #expect(setup.memory.level(for: dell) == .full)
}

@MainActor
@Test func aControllableDisplayWithoutRememberedDimmingIsLeftAlone() async {
    let setup = Setup(controllable: [dell])

    await setup.adapter.probe([dell])

    #expect(setup.dimmer.commands.isEmpty)
    #expect(setup.memory.remembered.isEmpty)
}

@MainActor
@Test func aDisplayThatIsStillNotControllableKeepsItsSoftwareDimming() async {
    let setup = Setup(remembered: [dell: BrightnessLevel(0.4)])

    await setup.adapter.probe([dell])

    #expect(setup.dimmer.commands.isEmpty)
    #expect(setup.memory.level(for: dell) == BrightnessLevel(0.4))
}

@MainActor
@Test func aControllableDisplayAlreadyAtFullIsNotResetAgain() async {
    let setup = Setup(controllable: [dell], remembered: [dell: .full])

    await setup.adapter.probe([dell])

    #expect(setup.dimmer.commands.isEmpty)
    #expect(setup.memory.remembered.isEmpty)
}

@MainActor
@Test func aDisplayThatWasNotProbedIsNotCleared() async {
    let setup = Setup(controllable: [dell, lg], remembered: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.3)])

    await setup.adapter.probe([dell])

    #expect(setup.dimmer.commands == [Command(level: .full, id: dell)])
    #expect(setup.memory.level(for: lg) == BrightnessLevel(0.3))
}

@MainActor
@Test func aSecondProbeDoesNotClearTheSameDisplayAgain() async {
    let setup = Setup(controllable: [dell], remembered: [dell: BrightnessLevel(0.4)])

    await setup.adapter.probe([dell])
    await setup.adapter.probe([dell])

    #expect(setup.dimmer.commands.count == 1)
    #expect(setup.memory.remembered.count == 1)
}

@MainActor
@Test func onlyTheDisplaysThatBecameControllableAreClearedAmongSeveralProbed() async {
    let setup = Setup(controllable: [dell], remembered: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.3)])

    await setup.adapter.probe([dell, lg])

    #expect(setup.dimmer.commands == [Command(level: .full, id: dell)])
    #expect(setup.memory.level(for: lg) == BrightnessLevel(0.3))
}

@MainActor
@Test func theDimmingIsClearedOnlyAfterTheProbeHasFinished() async {
    let setup = Setup(controllable: [dell], remembered: [dell: BrightnessLevel(0.4)])
    setup.prober.holdProbes()

    let probing = Task { await setup.adapter.probe([dell]) }
    #expect(await waitUntil { setup.prober.isRunning })
    #expect(setup.dimmer.commands.isEmpty)
    #expect(setup.memory.level(for: dell) == BrightnessLevel(0.4))
    setup.prober.releaseProbes()
    await probing.value

    #expect(setup.log.events == ["probe-end", "dim"])
}

@MainActor
@Test func aFailingDimmerWhileClearingDoesNotMakeTheProbeFail() async {
    let setup = Setup(controllable: [dell], remembered: [dell: BrightnessLevel(0.4)])
    setup.dimmer.failure = PortFailure()

    await setup.adapter.probe([dell])

    #expect(setup.recorder.failures.isEmpty)
    #expect(setup.memory.level(for: dell) == BrightnessLevel(0.4))
    #expect(setup.memory.remembered.isEmpty)
}

@MainActor
@Test func probingSchedulesNoTimers() async {
    let setup = Setup(controllable: [dell], remembered: [dell: BrightnessLevel(0.4)])

    await setup.adapter.probe([dell])
    setup.scheduler.advance(by: .seconds(30))

    #expect(setup.scheduler.scheduled.isEmpty)
}

@MainActor
@Test func aBurstOfDragsOnAMainDisplaySendsEveryLevelImmediatelyWithoutSchedulingWork() {
    let setup = Setup(controllable: [mainDisplay], throttled: [])

    setup.adapter.drag(to: BrightnessLevel(0.2), on: mainDisplay)
    setup.adapter.drag(to: BrightnessLevel(0.5), on: mainDisplay)
    setup.adapter.drag(to: BrightnessLevel(0.8), on: mainDisplay)

    #expect(setup.hardware.commands == [
        Command(level: BrightnessLevel(0.2), id: mainDisplay),
        Command(level: BrightnessLevel(0.5), id: mainDisplay),
        Command(level: BrightnessLevel(0.8), id: mainDisplay),
    ])
    #expect(setup.scheduler.scheduled.isEmpty)
}

@MainActor
@Test func aBurstOfDragsOnASoftwareDimmedDisplayAppliesEveryLevelImmediatelyWithoutSchedulingWork() {
    let setup = Setup(controllable: [], throttled: [])

    setup.adapter.drag(to: BrightnessLevel(0.2), on: dell)
    setup.adapter.drag(to: BrightnessLevel(0.5), on: dell)
    setup.adapter.drag(to: BrightnessLevel(0.8), on: dell)

    #expect(setup.dimmer.commands == [
        Command(level: BrightnessLevel(0.2), id: dell),
        Command(level: BrightnessLevel(0.5), id: dell),
        Command(level: BrightnessLevel(0.8), id: dell),
    ])
    #expect(setup.memory.level(for: dell) == BrightnessLevel(0.8))
    #expect(setup.scheduler.scheduled.isEmpty)
}

@MainActor
@Test func aMixedBurstSendsMainDisplayDragsImmediatelyWhileThrottlingAnExternalDisplay() {
    let setup = Setup(controllable: [mainDisplay, dell], throttled: [dell])

    setup.adapter.drag(to: BrightnessLevel(0.2), on: mainDisplay)
    setup.adapter.drag(to: BrightnessLevel(0.3), on: dell)
    setup.adapter.drag(to: BrightnessLevel(0.5), on: mainDisplay)
    setup.adapter.drag(to: BrightnessLevel(0.6), on: dell)
    setup.adapter.drag(to: BrightnessLevel(0.8), on: mainDisplay)
    setup.adapter.drag(to: BrightnessLevel(0.9), on: dell)

    #expect(setup.hardware.commands.filter { $0.id == mainDisplay } == [
        Command(level: BrightnessLevel(0.2), id: mainDisplay),
        Command(level: BrightnessLevel(0.5), id: mainDisplay),
        Command(level: BrightnessLevel(0.8), id: mainDisplay),
    ])
    #expect(setup.hardware.commands.filter { $0.id == dell } == [
        Command(level: BrightnessLevel(0.3), id: dell),
    ])

    setup.scheduler.advance(by: .milliseconds(49))
    #expect(setup.hardware.commands.filter { $0.id == dell }.count == 1)
    setup.scheduler.advance(by: .milliseconds(1))

    #expect(setup.hardware.commands.filter { $0.id == dell } == [
        Command(level: BrightnessLevel(0.3), id: dell),
        Command(level: BrightnessLevel(0.9), id: dell),
    ])
    #expect(setup.hardware.commands.filter { $0.id == mainDisplay }.count == 3)
}

@MainActor
@Test func aFailingDragOnAMainDisplayReportsTheFailureImmediately() {
    let setup = Setup(controllable: [mainDisplay], throttled: [])
    setup.adapter.drag(to: BrightnessLevel(0.2), on: mainDisplay)
    setup.hardware.failure = PortFailure()

    setup.adapter.drag(to: BrightnessLevel(0.8), on: mainDisplay)

    #expect(setup.recorder.failures.map(\.id) == [mainDisplay])
    #expect(setup.recorder.failures.first?.error as? PortFailure == PortFailure())
    #expect(setup.scheduler.scheduled.isEmpty)
}
