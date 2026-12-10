import DisplayKernel
import Testing
@testable import Brightness

@MainActor
private func currentBrightness(
    hardware: FakeHardware, memory: FakeDimmingMemory = FakeDimmingMemory()
) -> CurrentBrightness {
    CurrentBrightness(hardware: hardware, memory: memory)
}

@MainActor
@Test func controllableDisplayReadsItsHardwareBrightness() {
    let hardware = FakeHardware(controllable: [mainDisplay], levels: [mainDisplay: BrightnessLevel(0.35)])

    let reading = currentBrightness(hardware: hardware)(mainDisplay)

    #expect(reading == BrightnessReading(level: BrightnessLevel(0.35), mode: .hardware))
}

@MainActor
@Test func controllableDisplayIgnoresTheDimmingMemory() {
    let hardware = FakeHardware(controllable: [mainDisplay], levels: [mainDisplay: BrightnessLevel(0.35)])
    let memory = FakeDimmingMemory([mainDisplay: BrightnessLevel(0.9)])

    let reading = currentBrightness(hardware: hardware, memory: memory)(mainDisplay)

    #expect(reading == BrightnessReading(level: BrightnessLevel(0.35), mode: .hardware))
}

@MainActor
@Test func controllableDisplayThatCannotReadItsLevelIsReportedAtFull() {
    let hardware = FakeHardware(controllable: [dell])

    let reading = currentBrightness(hardware: hardware)(dell)

    #expect(reading == BrightnessReading(level: .full, mode: .hardware))
}

@MainActor
@Test func softwareDimmedDisplayReadsItsRememberedLevel() {
    let memory = FakeDimmingMemory([dell: BrightnessLevel(0.25)])

    let reading = currentBrightness(hardware: FakeHardware(), memory: memory)(dell)

    #expect(reading == BrightnessReading(level: BrightnessLevel(0.25), mode: .softwareDimming))
}

@MainActor
@Test func softwareDimmedDisplayWithoutMemoryIsReportedAtFull() {
    let reading = currentBrightness(hardware: FakeHardware())(dell)

    #expect(reading == BrightnessReading(level: .full, mode: .softwareDimming))
}

@MainActor
@Test func softwareDimmedDisplayIgnoresAnotherDisplaysMemory() {
    let memory = FakeDimmingMemory([lg: BrightnessLevel(0.25)])

    let reading = currentBrightness(hardware: FakeHardware(), memory: memory)(dell)

    #expect(reading == BrightnessReading(level: .full, mode: .softwareDimming))
}

@MainActor
@Test func displayThatGainsHardwareControlReadsHardwareNotTheRememberedDimmingLevel() {
    let hardware = FakeHardware(levels: [dell: BrightnessLevel(0.8)])
    let memory = FakeDimmingMemory([dell: BrightnessLevel(0.2)])
    let current = currentBrightness(hardware: hardware, memory: memory)
    hardware.controllable = [dell]

    let reading = current(dell)

    #expect(reading == BrightnessReading(level: BrightnessLevel(0.8), mode: .hardware))
}
