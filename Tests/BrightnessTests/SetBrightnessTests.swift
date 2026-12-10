import DisplayKernel
import Testing
@testable import Brightness

@MainActor
private struct Setup {
    let hardware: FakeHardware
    let dimmer = FakeDimmer()
    let memory: FakeDimmingMemory
    let setBrightness: SetBrightness

    init(controllable: Set<DisplayID> = [mainDisplay], remembered: [DisplayID: BrightnessLevel] = [:]) {
        hardware = FakeHardware(controllable: controllable)
        memory = FakeDimmingMemory(remembered)
        setBrightness = SetBrightness(hardware: hardware, dimmer: dimmer, memory: memory)
    }
}

@MainActor
@Test func controllableDisplayGetsHardwareBrightnessAtTheRequestedLevel() throws {
    let setup = Setup()

    let reading = try setup.setBrightness(BrightnessLevel(0.6), for: mainDisplay)

    #expect(reading.mode == .hardware)
    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.6), id: mainDisplay)])
}

@MainActor
@Test func hardwareReadingReportsTheExactRequestedLevel() throws {
    let setup = Setup()

    let reading = try setup.setBrightness(BrightnessLevel(0.6), for: mainDisplay)

    #expect(reading == BrightnessReading(level: BrightnessLevel(0.6), mode: .hardware))
}

@MainActor
@Test func hardwareReadingAtZeroReportsZero() throws {
    let setup = Setup()

    let reading = try setup.setBrightness(BrightnessLevel(0), for: mainDisplay)

    #expect(reading == BrightnessReading(level: BrightnessLevel(0), mode: .hardware))
}

@MainActor
@Test func softwareDimmingReadingReportsTheFlooredLevelBelowTheFloor() throws {
    let setup = Setup()

    let reading = try setup.setBrightness(BrightnessLevel(0.02), for: dell)

    #expect(reading == BrightnessReading(level: BrightnessLevel(0.1), mode: .softwareDimming))
}

@MainActor
@Test func softwareDimmingReadingReportsTheFlooredLevelForNotANumber() throws {
    let setup = Setup()

    let reading = try setup.setBrightness(BrightnessLevel(.nan), for: dell)

    #expect(reading == BrightnessReading(level: BrightnessLevel(0.1), mode: .softwareDimming))
}

@MainActor
@Test func softwareDimmingReadingReportsTheRequestedLevelAboveTheFloor() throws {
    let setup = Setup()

    let reading = try setup.setBrightness(BrightnessLevel(0.5), for: dell)

    #expect(reading == BrightnessReading(level: BrightnessLevel(0.5), mode: .softwareDimming))
}

@MainActor
@Test func hardwareBrightnessAllowsZero() throws {
    let setup = Setup()

    try setup.setBrightness(BrightnessLevel(0), for: mainDisplay)

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0), id: mainDisplay)])
}

@MainActor
@Test func hardwareBrightnessNeverTouchesTheDimmerOrTheMemory() throws {
    let setup = Setup()

    try setup.setBrightness(BrightnessLevel(0.05), for: mainDisplay)

    #expect(setup.dimmer.commands.isEmpty)
    #expect(setup.memory.remembered.isEmpty)
}

@MainActor
@Test func displayWithoutControllableHardwareBrightnessGetsSoftwareDimming() throws {
    let setup = Setup()

    let reading = try setup.setBrightness(BrightnessLevel(0.5), for: dell)

    #expect(reading.mode == .softwareDimming)
    #expect(setup.dimmer.commands == [Command(level: BrightnessLevel(0.5), id: dell)])
    #expect(setup.hardware.commands.isEmpty)
}

@MainActor
@Test func softwareDimmingBelowTheFloorIsAppliedAtTenPercent() throws {
    let setup = Setup()

    try setup.setBrightness(BrightnessLevel(0.02), for: dell)

    #expect(setup.dimmer.commands == [Command(level: BrightnessLevel(0.1), id: dell)])
}

@MainActor
@Test func softwareDimmingAtZeroIsAppliedAtTenPercent() throws {
    let setup = Setup()

    try setup.setBrightness(BrightnessLevel(0), for: dell)

    #expect(setup.dimmer.commands == [Command(level: BrightnessLevel(0.1), id: dell)])
}

@MainActor
@Test func softwareDimmingBelowTheFloorIsRememberedAtTenPercent() throws {
    let setup = Setup()

    try setup.setBrightness(BrightnessLevel(0.02), for: dell)

    #expect(setup.memory.remembered == [Command(level: BrightnessLevel(0.1), id: dell)])
}

@MainActor
@Test func softwareDimmingAtExactlyTenPercentPassesUnchanged() throws {
    let setup = Setup()

    try setup.setBrightness(BrightnessLevel(0.1), for: dell)

    #expect(setup.dimmer.commands == [Command(level: BrightnessLevel(0.1), id: dell)])
    #expect(setup.memory.remembered == [Command(level: BrightnessLevel(0.1), id: dell)])
}

@MainActor
@Test func softwareDimmingAtFullPassesUnchanged() throws {
    let setup = Setup()

    try setup.setBrightness(.full, for: dell)

    #expect(setup.dimmer.commands == [Command(level: .full, id: dell)])
    #expect(setup.memory.remembered == [Command(level: .full, id: dell)])
}

@MainActor
@Test func softwareDimmingOneDisplayLeavesAnotherDisplaysMemoryAlone() throws {
    let setup = Setup(remembered: [lg: BrightnessLevel(0.4)])

    try setup.setBrightness(BrightnessLevel(0.7), for: dell)

    #expect(setup.memory.remembered == [Command(level: BrightnessLevel(0.7), id: dell)])
    #expect(setup.memory.level(for: lg) == BrightnessLevel(0.4))
    #expect(setup.dimmer.commands.map(\.id) == [dell])
}

@MainActor
@Test func dimmerFailurePropagatesAndLeavesTheMemoryUnchanged() {
    let setup = Setup(remembered: [dell: BrightnessLevel(0.8)])
    setup.dimmer.failure = PortFailure()

    #expect(throws: PortFailure.self) {
        try setup.setBrightness(BrightnessLevel(0.3), for: dell)
    }

    #expect(setup.memory.remembered.isEmpty)
    #expect(setup.memory.level(for: dell) == BrightnessLevel(0.8))
}

@MainActor
@Test func hardwareFailurePropagatesWithoutFallingBackToTheDimmer() {
    let setup = Setup()
    setup.hardware.failure = PortFailure()

    #expect(throws: PortFailure.self) {
        try setup.setBrightness(BrightnessLevel(0.5), for: mainDisplay)
    }

    #expect(setup.dimmer.commands.isEmpty)
    #expect(setup.memory.remembered.isEmpty)
}

@MainActor
@Test func softwareDimmingOfANotANumberLevelAppliesAndRemembersTheFloor() throws {
    let setup = Setup()

    try setup.setBrightness(BrightnessLevel(.nan), for: dell)

    #expect(setup.dimmer.commands == [Command(level: BrightnessLevel(0.1), id: dell)])
    #expect(setup.memory.remembered == [Command(level: BrightnessLevel(0.1), id: dell)])
}

@MainActor
@Test func displayThatLosesHardwareControlIsDimmedAtTheFlooredLevel() throws {
    let setup = Setup()
    try setup.setBrightness(BrightnessLevel(0.6), for: mainDisplay)
    setup.hardware.controllable = []

    let reading = try setup.setBrightness(BrightnessLevel(0.03), for: mainDisplay)

    #expect(reading.mode == .softwareDimming)
    #expect(setup.dimmer.commands == [Command(level: BrightnessLevel(0.1), id: mainDisplay)])
    #expect(setup.memory.remembered == [Command(level: BrightnessLevel(0.1), id: mainDisplay)])
    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.6), id: mainDisplay)])
}
