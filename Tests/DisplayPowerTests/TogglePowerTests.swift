import DisplayKernel
import Testing
@testable import DisplayPower

@MainActor
private struct Setup {
    let list: DisplayList
    let memory: FakeMemory
    let powerSwitch = FakePowerSwitch()
    let disable: DisableDisplay
    let enable: EnableDisplay

    init(connected: [ConnectedDisplay], disabled: [DisplayID] = []) {
        let made = makeList(connected: connected, disabled: disabled)
        list = made.list
        memory = made.memory
        disable = DisableDisplay(list: list, memory: memory, powerSwitch: powerSwitch)
        enable = EnableDisplay(memory: memory, powerSwitch: powerSwitch)
    }

    func state(of id: DisplayID) -> DisplayState? {
        list.entries().first { $0.display.id == id }?.state
    }
}

@MainActor
@Test func disablingAnEnabledDisplayListsItAsDisabled() throws {
    let setup = Setup(connected: [main, dell])

    try setup.disable(dell.id)

    #expect(setup.powerSwitch.disabledIDs == [dell.id])
    #expect(setup.state(of: dell.id) == .disabled)
}

@MainActor
@Test func disablingTheMainDisplayIsAllowedWhileAnotherDisplayIsEnabled() throws {
    let setup = Setup(connected: [main, dell])

    try setup.disable(main.id)

    #expect(setup.state(of: main.id) == .disabled)
}

@MainActor
@Test func enablingADisabledDisplayListsItAsEnabled() throws {
    let setup = Setup(connected: [main, dell], disabled: [dell.id])

    try setup.enable(dell.id)

    #expect(setup.powerSwitch.enabledIDs == [dell.id])
    #expect(setup.state(of: dell.id) == .enabled)
}

@MainActor
@Test func theOnlyEnabledDisplayAmongDisabledOnesIsTheLastEnabledDisplay() {
    let setup = Setup(connected: [main, dell, lg], disabled: [dell.id, lg.id])

    #expect(throws: DisableRefusal.lastEnabledDisplay) { try setup.disable(main.id) }

    #expect(setup.powerSwitch.disabledIDs.isEmpty)
    #expect(setup.memory.disabledIDs() == [dell.id, lg.id])
    #expect(setup.state(of: main.id) == .enabled)
}

@MainActor
@Test func disablingAnAlreadyDisabledDisplayIsRejectedAndNothingChanges() {
    let setup = Setup(connected: [main, dell, lg], disabled: [dell.id])

    #expect(throws: DisableRefusal.alreadyDisabled) { try setup.disable(dell.id) }

    #expect(setup.powerSwitch.disabledIDs.isEmpty)
    #expect(setup.memory.disabledIDs() == [dell.id])
}

@MainActor
@Test func disablingADisplayThatIsNotConnectedIsRejectedAndNothingChanges() {
    let setup = Setup(connected: [main, dell])

    #expect(throws: DisableRefusal.notConnected) { try setup.disable(lg.id) }

    #expect(setup.powerSwitch.disabledIDs.isEmpty)
    #expect(setup.memory.disabledIDs().isEmpty)
}

@MainActor
@Test func enablingAnAlreadyEnabledDisplaySucceedsAndLeavesEveryDisplayEnabled() throws {
    let setup = Setup(connected: [main, dell])

    try setup.enable(dell.id)

    #expect(setup.memory.disabledIDs().isEmpty)
    #expect(setup.state(of: main.id) == .enabled)
    #expect(setup.state(of: dell.id) == .enabled)
}

@MainActor
@Test func displayBecomesDisableableAgainAfterAnotherDisplayIsEnabled() throws {
    let setup = Setup(connected: [main, dell], disabled: [dell.id])
    #expect(!setup.list.canDisable(main.id))

    try setup.enable(dell.id)

    #expect(setup.list.canDisable(main.id))
}

@MainActor
@Test func everyEnabledDisplayCanBeDisabledWhileTwoOrMoreAreEnabled() {
    let setup = Setup(connected: [main, dell, lg], disabled: [lg.id])

    #expect(setup.list.canDisable(main.id))
    #expect(setup.list.canDisable(dell.id))
}

@MainActor
@Test func theLastEnabledDisplayCannotBeDisabled() {
    let setup = Setup(connected: [main, dell], disabled: [dell.id])

    #expect(!setup.list.canDisable(main.id))
}

@MainActor
@Test func aDisabledDisplayCannotBeDisabled() {
    let setup = Setup(connected: [main, dell, lg], disabled: [dell.id])

    #expect(!setup.list.canDisable(dell.id))
}

@MainActor
@Test func disableFailureSurfacesTheErrorAndLeavesDisabledMemoryUnchanged() {
    let setup = Setup(connected: [main, dell])
    setup.powerSwitch.failingIDs = [dell.id]

    #expect(throws: SwitchFailure.self) { try setup.disable(dell.id) }

    #expect(setup.memory.disabledIDs().isEmpty)
    #expect(setup.state(of: dell.id) == .enabled)
}

@MainActor
@Test func enableFailureSurfacesTheErrorAndLeavesDisabledMemoryUnchanged() {
    let setup = Setup(connected: [main, dell], disabled: [dell.id])
    setup.powerSwitch.failingIDs = [dell.id]

    #expect(throws: SwitchFailure.self) { try setup.enable(dell.id) }

    #expect(setup.memory.disabledIDs() == [dell.id])
    #expect(setup.state(of: dell.id) == .disabled)
}

@MainActor
@Test func disablingOneDisplayLeavesEveryOtherDisplayUnchanged() throws {
    let setup = Setup(connected: [main, dell, lg], disabled: [lg.id])

    try setup.disable(dell.id)

    #expect(setup.state(of: main.id) == .enabled)
    #expect(setup.state(of: lg.id) == .disabled)
    #expect(setup.powerSwitch.disabledIDs == [dell.id])
    #expect(setup.powerSwitch.enabledIDs.isEmpty)
}

@MainActor
@Test func enablingOneDisplayLeavesEveryOtherDisplayUnchanged() throws {
    let setup = Setup(connected: [main, dell, lg], disabled: [dell.id, lg.id])

    try setup.enable(dell.id)

    #expect(setup.state(of: main.id) == .enabled)
    #expect(setup.state(of: lg.id) == .disabled)
    #expect(setup.powerSwitch.enabledIDs == [dell.id])
    #expect(setup.powerSwitch.disabledIDs.isEmpty)
}

@MainActor
@Test func aDisabledDisplayIsRefusedAsAlreadyDisabledEvenWhenOnlyOneDisplayIsEnabled() {
    let setup = Setup(connected: [main, dell], disabled: [dell.id])

    #expect(throws: DisableRefusal.alreadyDisabled) { try setup.disable(dell.id) }

    #expect(setup.powerSwitch.disabledIDs.isEmpty)
    #expect(setup.memory.disabledIDs() == [dell.id])
}

@MainActor
@Test func aDisplayThatIsNotConnectedCannotBeDisabled() {
    let setup = Setup(connected: [main, dell])

    #expect(!setup.list.canDisable(lg.id))
}

@MainActor
@Test func aDisplayOutOfTheArrangementDoesNotCountAsEnabledForTheLastEnabledDisplayRule() {
    let setup = Setup(connected: [main, dell.outOfArrangement])

    #expect(!setup.list.canDisable(main.id))
    #expect(setup.list.disableRefusal(main.id) == .lastEnabledDisplay)
}

@MainActor
@Test func disablingIsRefusedWhileTheOtherEnabledDisplayIsOutOfTheArrangement() {
    let setup = Setup(connected: [main, dell.outOfArrangement])

    #expect(throws: DisableRefusal.lastEnabledDisplay) { try setup.disable(main.id) }

    #expect(setup.powerSwitch.disabledIDs.isEmpty)
}
