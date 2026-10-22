import DisplayKernel
import Testing
@testable import DisplayPower

@MainActor
private struct Setup {
    let catalog: FakeCatalog
    let memory: FakeMemory
    let powerSwitch = FakePowerSwitch()
    let restore: RestoreAllDisplays

    init(connected: [ConnectedDisplay], disabled: [DisplayID] = []) {
        catalog = FakeCatalog(connected)
        memory = FakeMemory(disabled: disabled)
        restore = RestoreAllDisplays(
            list: DisplayList(catalog: catalog, memory: memory), memory: memory, powerSwitch: powerSwitch)
    }
}

@MainActor
@Test func launchAfterACrashEnablesADisplayStillOffEvenWhenMemoryIsEmpty() throws {
    let setup = Setup(connected: [main, dell.outOfArrangement])

    try setup.restore()

    #expect(setup.powerSwitch.enabledIDs == [dell.id])
    #expect(setup.memory.disabledIDs().isEmpty)
}

@MainActor
@Test func quitEnablesEveryDisabledDisplay() throws {
    let setup = Setup(
        connected: [main.outOfArrangement, dell.outOfArrangement, lg.outOfArrangement],
        disabled: [main.id, dell.id, lg.id])

    try setup.restore()

    #expect(Set(setup.powerSwitch.enabledIDs) == [main.id, dell.id, lg.id])
    #expect(setup.powerSwitch.enabledIDs.count == 3)
}

@MainActor
@Test func restoreLeavesEnabledDisplaysInTheArrangementUntouched() throws {
    let setup = Setup(connected: [main, dell.outOfArrangement, lg], disabled: [dell.id])

    try setup.restore()

    #expect(setup.powerSwitch.enabledIDs == [dell.id])
}

@MainActor
@Test func restoreWithNothingToRestoreMakesNoPowerSwitchCall() throws {
    let setup = Setup(connected: [main, dell])

    try setup.restore()

    #expect(setup.powerSwitch.enabledIDs.isEmpty)
    #expect(setup.powerSwitch.disabledIDs.isEmpty)
}

@MainActor
@Test func restoreNeverDisablesAnyDisplay() throws {
    let setup = Setup(connected: [main, dell.outOfArrangement, lg.outOfArrangement], disabled: [lg.id])

    try setup.restore()

    #expect(setup.powerSwitch.disabledIDs.isEmpty)
}

@MainActor
@Test func restoreOnlyForgetsARememberedDisplayMacOSAlreadyBroughtBack() throws {
    let setup = Setup(connected: [main, dell], disabled: [dell.id])

    try setup.restore()

    #expect(setup.powerSwitch.enabledIDs.isEmpty)
    #expect(setup.memory.disabledIDs().isEmpty)
}

@MainActor
@Test func failureToEnableOneDisplayStillEnablesTheOthersAndSurfacesTheError() {
    let setup = Setup(
        connected: [main.outOfArrangement, dell.outOfArrangement, lg.outOfArrangement],
        disabled: [main.id, dell.id, lg.id])
    setup.powerSwitch.failingIDs = [main.id]

    #expect(throws: SwitchFailure.self) { try setup.restore() }

    #expect(setup.powerSwitch.enabledIDs == [dell.id, lg.id])
}

@MainActor
@Test func displayThatFailedToEnableStaysRememberedAsDisabled() {
    let setup = Setup(
        connected: [main.outOfArrangement, dell.outOfArrangement], disabled: [main.id, dell.id])
    setup.powerSwitch.failingIDs = [dell.id]

    #expect(throws: SwitchFailure.self) { try setup.restore() }

    #expect(setup.memory.disabledIDs() == [dell.id])
}

@MainActor
@Test func restoreForgetsRememberedDisplaysThatAreNoLongerConnected() throws {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id, lg.id])

    try setup.restore()

    #expect(setup.powerSwitch.enabledIDs == [dell.id])
    #expect(setup.memory.disabledIDs().isEmpty)
}
