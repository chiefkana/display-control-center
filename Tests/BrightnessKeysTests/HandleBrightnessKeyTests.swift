import Brightness
import DisplayKernel
import DisplayPower
import Testing
@testable import BrightnessKeys

@MainActor
private struct Setup {
    let hardware: FakeHardware
    let dimmer = FakeDimmer()
    let memory: FakeDimmingMemory
    let cursor = FakeCursorDisplays()
    let states: FakeDisplayStates
    let indicator = FakeBrightnessIndicator()
    let handle: HandleBrightnessKey

    init(
        controllable: Set<DisplayID> = [mainDisplay],
        levels: [DisplayID: BrightnessLevel] = [:],
        remembered: [DisplayID: BrightnessLevel] = [:],
        states: [DisplayID: DisplayState] = [mainDisplay: .enabled, dell: .enabled, lg: .enabled]
    ) {
        hardware = FakeHardware(controllable: controllable, levels: levels)
        memory = FakeDimmingMemory(remembered)
        self.states = FakeDisplayStates(states)
        let set = SetBrightness(hardware: hardware, dimmer: dimmer, memory: memory)
        let current = CurrentBrightness(hardware: hardware, memory: memory)
        handle = HandleBrightnessKey(
            cursor: cursor,
            states: self.states,
            current: current,
            set: set,
            indicator: indicator
        )
    }
}

private let up = KeyPress(key: .up, isFineStep: false)
private let down = KeyPress(key: .down, isFineStep: false)
private let fineUp = KeyPress(key: .up, isFineStep: true)
private let fineDown = KeyPress(key: .down, isFineStep: true)

@MainActor
@Test func normalUpPressRaisesHardwareBrightnessByOneThirtySecond() {
    let setup = Setup(levels: [mainDisplay: BrightnessLevel(0.5)])
    setup.cursor.display = mainDisplay

    _ = setup.handle(up)

    #expect(setup.hardware.commands.map(\.level) == [BrightnessLevel(0.53125)])
}

@MainActor
@Test func normalDownPressLowersHardwareBrightnessByOneThirtySecond() {
    let setup = Setup(levels: [mainDisplay: BrightnessLevel(0.5)])
    setup.cursor.display = mainDisplay

    _ = setup.handle(down)

    #expect(setup.hardware.commands.map(\.level) == [BrightnessLevel(0.46875)])
}

@MainActor
@Test func optionShiftPressStepsByOneOneHundredTwentyEighth() {
    let setup = Setup(levels: [mainDisplay: BrightnessLevel(0.5)])
    setup.cursor.display = mainDisplay

    _ = setup.handle(fineUp)
    _ = setup.handle(fineDown)

    #expect(setup.hardware.commands.map(\.level) == [BrightnessLevel(0.5078125), BrightnessLevel(0.5)])
}

@MainActor
@Test func upPressAtFullStaysFullAndIsHandled() {
    let setup = Setup(levels: [mainDisplay: .full])
    setup.cursor.display = mainDisplay

    let outcome = setup.handle(up)

    #expect(setup.hardware.commands.map(\.level) == [.full])
    #expect(outcome == .handled)
    #expect(setup.indicator.shown == [Shown(level: .full, id: mainDisplay, mode: .hardware)])
}

@MainActor
@Test func downPressAtZeroStaysZeroAndIsHandled() {
    let setup = Setup(levels: [mainDisplay: BrightnessLevel(0)])
    setup.cursor.display = mainDisplay

    let outcome = setup.handle(down)

    #expect(setup.hardware.commands.map(\.level) == [BrightnessLevel(0)])
    #expect(outcome == .handled)
    #expect(setup.indicator.shown == [Shown(level: BrightnessLevel(0), id: mainDisplay, mode: .hardware)])
}

@MainActor
@Test func indicatorShowsTheAppliedLevelWhenHardwareReadBackIsUnavailable() {
    let setup = Setup(levels: [mainDisplay: BrightnessLevel(0.5)])
    setup.cursor.display = mainDisplay
    setup.hardware.readableAfterSet = false

    _ = setup.handle(up)

    #expect(setup.hardware.commands.map(\.level) == [BrightnessLevel(0.53125)])
    #expect(setup.indicator.shown == [Shown(level: BrightnessLevel(0.53125), id: mainDisplay, mode: .hardware)])
}

@MainActor
@Test func pressChangesTheEnabledDisplayUnderTheCursorOnly() {
    let setup = Setup(
        controllable: [mainDisplay, dell],
        levels: [mainDisplay: BrightnessLevel(0.5), dell: BrightnessLevel(0.5)]
    )
    setup.cursor.display = dell

    let outcome = setup.handle(up)

    #expect(setup.hardware.commands.map(\.id) == [dell])
    #expect(outcome == .handled)
}

@MainActor
@Test func disabledDisplayUnderCursorIsNotChangedAndPassesThrough() {
    let setup = Setup(
        controllable: [dell],
        levels: [dell: BrightnessLevel(0.5)],
        states: [dell: .disabled]
    )
    setup.cursor.display = dell

    let outcome = setup.handle(up)

    #expect(outcome == .passedThrough)
    #expect(setup.hardware.commands.isEmpty)
    #expect(setup.dimmer.commands.isEmpty)
    #expect(setup.memory.remembered.isEmpty)
    #expect(setup.indicator.shown.isEmpty)
}

@MainActor
@Test func cursorOnNoDisplayPassesThroughAndSetsNothing() {
    let setup = Setup(levels: [mainDisplay: BrightnessLevel(0.5)])
    setup.cursor.display = nil

    let outcome = setup.handle(up)

    #expect(outcome == .passedThrough)
    #expect(setup.hardware.commands.isEmpty)
    #expect(setup.indicator.shown.isEmpty)
}

@MainActor
@Test func cursorOnDisplayWithUnknownStatePassesThroughAndSetsNothing() {
    let setup = Setup(levels: [mainDisplay: BrightnessLevel(0.5)], states: [:])
    setup.cursor.display = mainDisplay

    let outcome = setup.handle(up)

    #expect(outcome == .passedThrough)
    #expect(setup.hardware.commands.isEmpty)
    #expect(setup.indicator.shown.isEmpty)
}

@MainActor
@Test func successfulPressShowsIndicatorOnceWithTheNewLevelAndHardwareMode() {
    let setup = Setup(levels: [mainDisplay: BrightnessLevel(0.5)])
    setup.cursor.display = mainDisplay

    _ = setup.handle(up)

    #expect(setup.indicator.shown.count == 1)
    #expect(setup.indicator.shown.first?.level == BrightnessLevel(0.53125))
    #expect(setup.indicator.shown.first?.id == mainDisplay)
    #expect(setup.indicator.shown.first?.mode == .hardware)
}

@MainActor
@Test func successfulPressOnSoftwareDimmedDisplayShowsIndicatorWithSoftwareDimmingMode() {
    let setup = Setup(controllable: [], remembered: [dell: BrightnessLevel(0.5)])
    setup.cursor.display = dell

    _ = setup.handle(up)

    #expect(setup.indicator.shown.count == 1)
    #expect(setup.indicator.shown.first?.mode == .softwareDimming)
    #expect(setup.indicator.shown.first?.id == dell)
}

@MainActor
@Test func failedSetIsHandledWithoutIndicatorAndDoesNotThrow() {
    let setup = Setup(levels: [mainDisplay: BrightnessLevel(0.5)])
    setup.cursor.display = mainDisplay
    setup.hardware.failure = PortFailure()

    let outcome = setup.handle(up)

    #expect(outcome == .handled)
    #expect(setup.indicator.shown.isEmpty)
}

@MainActor
@Test func softwareDimmingStepBelowTheFloorIsAppliedAtTheFloorAndShownAtTheFloor() {
    let setup = Setup(controllable: [], remembered: [dell: BrightnessLevel(0.12)])
    setup.cursor.display = dell

    _ = setup.handle(down)

    #expect(setup.memory.remembered.map(\.level) == [BrightnessLevel(0.1)])
    #expect(setup.indicator.shown.map(\.level) == [BrightnessLevel(0.1)])
}

@MainActor
@Test func indicatorLevelMatchesTheLevelReadBackAfterTheChange() {
    let setup = Setup(controllable: [], remembered: [dell: BrightnessLevel(0.12)])
    setup.cursor.display = dell

    _ = setup.handle(down)

    let readBack = CurrentBrightness(hardware: setup.hardware, memory: setup.memory)(dell)
    #expect(setup.indicator.shown.map(\.level) == [readBack.level])
}

@MainActor
@Test func consecutivePressesAccumulateFromTheCurrentLevel() {
    let setup = Setup(levels: [mainDisplay: BrightnessLevel(0.5)])
    setup.cursor.display = mainDisplay

    _ = setup.handle(up)
    _ = setup.handle(up)

    #expect(setup.hardware.commands.map(\.level) == [BrightnessLevel(0.53125), BrightnessLevel(0.5625)])
}
