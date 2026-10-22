import DisplayKernel
import Testing
@testable import DisplayPower

@MainActor
private struct Setup {
    let catalog: FakeCatalog
    let memory: FakeMemory
    let powerSwitch = FakePowerSwitch()
    let known: FakeKnownDisplayIDs
    let restore: RestoreAllDisplays

    init(connected: [ConnectedDisplay], disabled: [DisplayID] = [], known: [DisplayID] = []) {
        catalog = FakeCatalog(connected)
        memory = FakeMemory(disabled: disabled)
        self.known = FakeKnownDisplayIDs(known)
        restore = RestoreAllDisplays(
            list: DisplayList(catalog: catalog, memory: memory), memory: memory, powerSwitch: powerSwitch,
            knownDisplayIDs: self.known)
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

@MainActor
@Test func restoreEnablesAKnownDisplayTheCatalogOmitsEntirely() throws {
    let setup = Setup(connected: [dell], known: [main.id, dell.id])

    try setup.restore()

    #expect(setup.powerSwitch.enabledIDs == [main.id])
}

@MainActor
@Test func restoreDoesNotEnableKnownDisplaysListedInTheArrangement() throws {
    let setup = Setup(connected: [main, dell, lg], known: [main.id, dell.id, lg.id])

    try setup.restore()

    #expect(setup.powerSwitch.enabledIDs.isEmpty)
}

@MainActor
@Test func restoreEnablesADisabledDisplayOnceEvenWhenItIsAlsoKnown() throws {
    let setup = Setup(connected: [main.outOfArrangement], disabled: [main.id], known: [main.id])

    try setup.restore()

    #expect(setup.powerSwitch.enabledIDs == [main.id])
}

@MainActor
@Test func failureToEnableAKnownDisplayDoesNotThrowAndTheOthersAreStillEnabled() throws {
    let setup = Setup(connected: [dell], known: [main.id, lg.id])
    setup.powerSwitch.failingIDs = [main.id]

    try setup.restore()

    #expect(setup.powerSwitch.enabledIDs == [lg.id])
}

@MainActor
@Test func knownDisplayFailuresDoNotHideAFailureOfAListedDisabledDisplay() {
    let setup = Setup(
        connected: [dell.outOfArrangement], disabled: [dell.id], known: [main.id, lg.id])
    setup.powerSwitch.failingIDs = [main.id, dell.id]

    #expect(throws: SwitchFailure.self) { try setup.restore() }

    #expect(setup.powerSwitch.enabledIDs == [lg.id])
}

@MainActor
@Test func restoreWithKnownDisplaysNeverDisablesAnyDisplay() throws {
    let setup = Setup(connected: [dell], known: [main.id, dell.id, lg.id])

    try setup.restore()

    #expect(setup.powerSwitch.disabledIDs.isEmpty)
}
