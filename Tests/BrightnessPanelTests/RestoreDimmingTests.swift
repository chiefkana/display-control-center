import Brightness
import DisplayKernel
import Testing
@testable import BrightnessPanel

@MainActor
private struct RestoreSetup {
    let hardware: FakeHardware
    let dimmer = FakeDimmer()
    let memory: FakeDimmingMemory
    let displays: FakeDimmedDisplays
    let restore: RestoreDimming

    init(
        listed: [DisplayID],
        controllable: Set<DisplayID> = [],
        remembered: [DisplayID: BrightnessLevel] = [:]
    ) {
        hardware = FakeHardware(controllable: controllable)
        memory = FakeDimmingMemory(remembered)
        displays = FakeDimmedDisplays(listed)
        restore = RestoreDimming(displays: displays, hardware: hardware, dimmer: dimmer, memory: memory)
    }
}

@MainActor
@Test func aSoftwareDimmedDisplayIsRestoredToFullThroughTheDimmer() {
    let setup = RestoreSetup(listed: [dell], remembered: [dell: BrightnessLevel(0.4)])

    setup.restore()

    #expect(setup.dimmer.commands == [Command(level: .full, id: dell)])
}

@MainActor
@Test func aHardwareControllableDisplayWithARememberedLevelIsNotTouched() {
    let setup = RestoreSetup(listed: [dell], controllable: [dell], remembered: [dell: BrightnessLevel(0.4)])

    setup.restore()

    #expect(setup.dimmer.commands.isEmpty)
}

@MainActor
@Test func aDisplayWithNoRememberedLevelIsNotTouched() {
    let setup = RestoreSetup(listed: [dell])

    setup.restore()

    #expect(setup.dimmer.commands.isEmpty)
}

@MainActor
@Test func aDisplayRememberedAtFullIsNotTouched() {
    let setup = RestoreSetup(listed: [dell], remembered: [dell: .full])

    setup.restore()

    #expect(setup.dimmer.commands.isEmpty)
}

@MainActor
@Test func aDisplayThatIsNotListedIsNotTouchedEvenWithARememberedLevel() {
    let setup = RestoreSetup(listed: [dell], remembered: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.3)])

    setup.restore()

    #expect(setup.dimmer.commands == [Command(level: .full, id: dell)])
}

@MainActor
@Test func everyQualifyingDisplayIsRestoredInListOrder() {
    let setup = RestoreSetup(
        listed: [lg, dell, mainDisplay], controllable: [mainDisplay],
        remembered: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.3), mainDisplay: BrightnessLevel(0.5)])

    setup.restore()

    #expect(setup.dimmer.commands == [Command(level: .full, id: lg), Command(level: .full, id: dell)])
}

@MainActor
@Test func aDimmerFailureOnOneDisplayDoesNotStopTheOthers() {
    let setup = RestoreSetup(listed: [dell, lg], remembered: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.3)])
    setup.dimmer.failures[dell] = PortFailure()

    setup.restore()

    #expect(setup.dimmer.commands == [Command(level: .full, id: lg)])
}

@MainActor
@Test func aDimmerFailureIsNeverThrownOutOfTheRestore() {
    let setup = RestoreSetup(listed: [dell], remembered: [dell: BrightnessLevel(0.4)])
    setup.dimmer.failure = PortFailure()

    setup.restore()

    #expect(setup.dimmer.commands.isEmpty)
}

@MainActor
@Test func theDimmingMemoryIsLeftUntouchedSoTheNextLaunchReappliesIt() {
    let setup = RestoreSetup(listed: [dell], remembered: [dell: BrightnessLevel(0.4)])

    setup.restore()

    #expect(setup.memory.remembered.isEmpty)
    #expect(setup.memory.level(for: dell) == BrightnessLevel(0.4))
}

@MainActor
@Test func anEmptyListCallsNothing() {
    let setup = RestoreSetup(listed: [], remembered: [dell: BrightnessLevel(0.4)])

    setup.restore()

    #expect(setup.dimmer.commands.isEmpty)
}

@MainActor
@Test func quittingWithoutAnyDimmingNeverCallsTheDimmer() {
    let setup = RestoreSetup(listed: [mainDisplay, dell, lg], controllable: [mainDisplay])

    setup.restore()

    #expect(setup.dimmer.commands.isEmpty)
    #expect(setup.memory.remembered.isEmpty)
}

@MainActor
@Test func restoringTwiceRestoresAgainBecauseTheMemoryIsKept() {
    let setup = RestoreSetup(listed: [dell], remembered: [dell: BrightnessLevel(0.4)])

    setup.restore()
    setup.restore()

    #expect(setup.dimmer.commands.count == 2)
}
