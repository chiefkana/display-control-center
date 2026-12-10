import DisplayKernel
import Testing
@testable import Brightness

@MainActor
private struct Setup {
    let displays: FakeDimmedDisplays
    let hardware: FakeHardware
    let dimmer = FakeDimmer()
    let memory: FakeDimmingMemory
    let reapply: ReapplyDimming

    init(
        displays: [DisplayID] = [dell],
        controllable: Set<DisplayID> = [],
        remembered: [DisplayID: BrightnessLevel] = [:]
    ) {
        self.displays = FakeDimmedDisplays(displays)
        hardware = FakeHardware(controllable: controllable)
        memory = FakeDimmingMemory(remembered)
        reapply = ReapplyDimming(
            displays: self.displays,
            hardware: hardware,
            dimmer: dimmer,
            memory: memory
        )
    }
}

@MainActor
@Test func rememberedLevelIsReappliedThroughTheDimmer() throws {
    let setup = Setup(remembered: [dell: BrightnessLevel(0.4)])

    try setup.reapply()

    #expect(setup.dimmer.commands == [Command(level: BrightnessLevel(0.4), id: dell)])
}

@MainActor
@Test func everyListedDisplayWithMemoryIsReappliedAtItsOwnLevel() throws {
    let setup = Setup(
        displays: [dell, lg],
        remembered: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.7)]
    )

    try setup.reapply()

    #expect(setup.dimmer.commands == [
        Command(level: BrightnessLevel(0.4), id: dell),
        Command(level: BrightnessLevel(0.7), id: lg),
    ])
}

@MainActor
@Test func displayWithoutMemoryIsNotDimmedAndLeavesTheMemoryAlone() throws {
    let setup = Setup(displays: [dell, lg], remembered: [lg: BrightnessLevel(0.7)])

    try setup.reapply()

    #expect(setup.dimmer.commands == [Command(level: BrightnessLevel(0.7), id: lg)])
    #expect(setup.memory.remembered.isEmpty)
    #expect(setup.memory.level(for: dell) == nil)
}

@MainActor
@Test func displayWithControllableHardwareBrightnessIsNotDimmed() throws {
    let setup = Setup(
        displays: [mainDisplay, dell],
        controllable: [mainDisplay],
        remembered: [mainDisplay: BrightnessLevel(0.5), dell: BrightnessLevel(0.4)]
    )

    try setup.reapply()

    #expect(setup.dimmer.commands == [Command(level: BrightnessLevel(0.4), id: dell)])
    #expect(setup.hardware.commands.isEmpty)
}

@MainActor
@Test func displayNotListedIsNotDimmedEvenWithMemory() throws {
    let setup = Setup(displays: [dell], remembered: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.7)])

    try setup.reapply()

    #expect(setup.dimmer.commands.map(\.id) == [dell])
}

@MainActor
@Test func noListedDisplaysMeansNoDimmerCalls() throws {
    let setup = Setup(displays: [], remembered: [dell: BrightnessLevel(0.4)])

    try setup.reapply()

    #expect(setup.dimmer.commands.isEmpty)
}

@MainActor
@Test func reapplyingNeverModifiesTheMemory() throws {
    let setup = Setup(displays: [dell, lg], remembered: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.7)])

    try setup.reapply()

    #expect(setup.memory.remembered.isEmpty)
    #expect(setup.memory.level(for: dell) == BrightnessLevel(0.4))
    #expect(setup.memory.level(for: lg) == BrightnessLevel(0.7))
}

@MainActor
@Test func reapplyingAtTheFloorKeepsTheFloor() throws {
    let setup = Setup(remembered: [dell: .dimmingFloor])

    try setup.reapply()

    #expect(setup.dimmer.commands == [Command(level: .dimmingFloor, id: dell)])
}

@MainActor
@Test func dimmerFailureOnOneDisplayDoesNotStopTheOthers() {
    let setup = Setup(
        displays: [dell, lg],
        remembered: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.7)]
    )
    setup.dimmer.failures[dell] = DisplayFailure(id: dell)

    #expect(throws: DisplayFailure.self) { try setup.reapply() }

    #expect(setup.dimmer.commands == [Command(level: BrightnessLevel(0.7), id: lg)])
}

@MainActor
@Test func theFirstDimmerErrorIsRethrownAtTheEnd() {
    let setup = Setup(
        displays: [dell, lg],
        remembered: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.7)]
    )
    setup.dimmer.failures[dell] = DisplayFailure(id: dell)
    setup.dimmer.failures[lg] = DisplayFailure(id: lg)

    #expect(throws: DisplayFailure(id: dell)) { try setup.reapply() }
}

@MainActor
@Test func aDimmerFailureLeavesTheMemoryUnchanged() {
    let setup = Setup(remembered: [dell: BrightnessLevel(0.4)])
    setup.dimmer.failure = PortFailure()

    #expect(throws: PortFailure.self) { try setup.reapply() }

    #expect(setup.memory.remembered.isEmpty)
    #expect(setup.memory.level(for: dell) == BrightnessLevel(0.4))
}
