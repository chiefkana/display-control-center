import DisplayKernel
import Testing
@testable import DisplayPower

private let macA = ConnectedDisplay(
    id: DisplayID(11), name: "Mac A", kind: .external, resolution: Resolution(width: 2560, height: 1440),
    isInArrangement: true)
private let macB = ConnectedDisplay(
    id: DisplayID(12), name: "Mac B", kind: .external, resolution: Resolution(width: 2560, height: 1440),
    isInArrangement: true)
private let macC = ConnectedDisplay(
    id: DisplayID(13), name: "Mac C", kind: .external, resolution: Resolution(width: 2560, height: 1440),
    isInArrangement: true)

@MainActor
private struct Setup {
    let catalog: FakeCatalog
    let memory: FakeMemory
    let powerSwitch = FakePowerSwitch()
    let list: DisplayList
    let handle: HandleDisplaysChanged

    init(connected: [ConnectedDisplay], disabled: [DisplayID] = []) {
        let made = makeList(connected: connected, disabled: disabled)
        catalog = made.catalog
        memory = made.memory
        list = made.list
        handle = HandleDisplaysChanged(list: list, memory: memory, powerSwitch: powerSwitch)
    }

    func state(of id: DisplayID) -> DisplayState? {
        list.entries().first { $0.display.id == id }?.state
    }
}

@MainActor
@Test func unpluggingTheOnlyEnabledExternalDisplayEnablesTheDisabledMainDisplay() throws {
    let setup = Setup(connected: [main.outOfArrangement, dell], disabled: [main.id])
    setup.catalog.displays = [main.outOfArrangement]

    try setup.handle()

    #expect(setup.powerSwitch.enabledIDs == [main.id])
    #expect(setup.state(of: main.id) == .enabled)
    #expect(setup.memory.disabledIDs().isEmpty)
}

@MainActor
@Test func unpluggingTheOnlyEnabledDisplayOnADesktopMacEnablesTheMostRecentlyDisabledDisplay() throws {
    let setup = Setup(
        connected: [macA.outOfArrangement, macB.outOfArrangement, macC], disabled: [macA.id, macB.id])
    setup.catalog.displays = [macA.outOfArrangement, macB.outOfArrangement]

    try setup.handle()

    #expect(setup.powerSwitch.enabledIDs == [macB.id])
    #expect(setup.memory.disabledIDs() == [macA.id])
    #expect(setup.state(of: macB.id) == .enabled)
    #expect(setup.state(of: macA.id) == .disabled)
}

@MainActor
@Test func rescueEnablesExactlyOneDisplayWhenSeveralAreDisabled() throws {
    let setup = Setup(
        connected: [main.outOfArrangement, macA.outOfArrangement, macB.outOfArrangement, dell],
        disabled: [main.id, macA.id, macB.id])
    setup.catalog.displays = [main.outOfArrangement, macA.outOfArrangement, macB.outOfArrangement]

    try setup.handle()

    #expect(setup.powerSwitch.enabledIDs.count == 1)
    #expect(setup.memory.disabledIDs() == [macA.id, macB.id])
}

@MainActor
@Test func rescuePrefersTheMainDisplayOverAMoreRecentlyDisabledExternalDisplay() throws {
    let setup = Setup(
        connected: [main.outOfArrangement, lg.outOfArrangement, dell], disabled: [main.id, lg.id])
    setup.catalog.displays = [main.outOfArrangement, lg.outOfArrangement]

    try setup.handle()

    #expect(setup.powerSwitch.enabledIDs == [main.id])
    #expect(setup.memory.disabledIDs() == [lg.id])
}

@MainActor
@Test func noRescueWhileAnEnabledDisplayRemains() throws {
    let setup = Setup(connected: [main, dell.outOfArrangement, lg], disabled: [dell.id])
    setup.catalog.displays = [main, dell.outOfArrangement]

    try setup.handle()

    #expect(setup.powerSwitch.enabledIDs.isEmpty)
    #expect(setup.memory.disabledIDs() == [dell.id])
}

@MainActor
@Test func noRescueWhenNoDisplayIsConnected() throws {
    let setup = Setup(connected: [dell.outOfArrangement], disabled: [dell.id])
    setup.catalog.displays = []

    try setup.handle()

    #expect(setup.powerSwitch.enabledIDs.isEmpty)
    #expect(setup.powerSwitch.disabledIDs.isEmpty)
}

@MainActor
@Test func unpluggedDisabledDisplayIsForgottenOnEveryChange() throws {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.catalog.displays = [main]

    try setup.handle()

    #expect(setup.memory.disabledIDs().isEmpty)
}

@MainActor
@Test func disabledDisplayUnpluggedAndPluggedBackIsEnabled() throws {
    let setup = Setup(connected: [main, dell.outOfArrangement], disabled: [dell.id])
    setup.catalog.displays = [main]
    try setup.handle()

    setup.catalog.displays = [main, dell.outOfArrangement]
    try setup.handle()

    #expect(setup.powerSwitch.enabledIDs == [dell.id])
    #expect(setup.state(of: dell.id) == .enabled)
}

@MainActor
@Test func reconnectedDisplayNotInTheArrangementIsEnabledWithoutRescue() throws {
    let setup = Setup(connected: [main, dell.outOfArrangement])

    try setup.handle()

    #expect(setup.powerSwitch.enabledIDs == [dell.id])
    #expect(setup.powerSwitch.disabledIDs.isEmpty)
}

@MainActor
@Test func reconnectNeverDisablesAnyDisplay() throws {
    let setup = Setup(connected: [main, dell.outOfArrangement, lg.outOfArrangement], disabled: [lg.id])

    try setup.handle()

    #expect(setup.powerSwitch.disabledIDs.isEmpty)
    #expect(setup.memory.disabledIDs() == [lg.id])
}

@MainActor
@Test func wakeNeverDisablesAnyDisplay() throws {
    let setup = Setup(connected: [main, dell.outOfArrangement, lg], disabled: [dell.id])

    try setup.handle()

    #expect(setup.powerSwitch.disabledIDs.isEmpty)
}

@MainActor
@Test func wakeWithNothingChangedKeepsEveryDisplaysEnabledState() throws {
    let setup = Setup(connected: [main, dell.outOfArrangement, lg], disabled: [dell.id])
    let before = setup.list.entries()

    try setup.handle()

    #expect(setup.list.entries() == before)
    #expect(setup.memory.disabledIDs() == [dell.id])
    #expect(setup.powerSwitch.enabledIDs.isEmpty)
    #expect(setup.powerSwitch.disabledIDs.isEmpty)
}

@MainActor
@Test func displayMacOSReEnabledIsForgottenAndNeverDisabledAgain() throws {
    let setup = Setup(connected: [main, dell], disabled: [dell.id])

    try setup.handle()

    #expect(setup.memory.disabledIDs().isEmpty)
    #expect(setup.state(of: dell.id) == .enabled)
    #expect(setup.powerSwitch.disabledIDs.isEmpty)
    #expect(setup.powerSwitch.enabledIDs.isEmpty)
}

@MainActor
@Test func reconcileKeepsOtherDisabledDisplaysRemembered() throws {
    let setup = Setup(connected: [main, dell, lg.outOfArrangement], disabled: [dell.id, lg.id])

    try setup.handle()

    #expect(setup.memory.disabledIDs() == [lg.id])
}

@MainActor
@Test func reconcileHappensBeforeRescueSoAReEnabledMainDisplayNeedsNoRescue() throws {
    let setup = Setup(connected: [main, lg.outOfArrangement], disabled: [main.id, lg.id])

    try setup.handle()

    #expect(setup.powerSwitch.enabledIDs.isEmpty)
    #expect(setup.memory.disabledIDs() == [lg.id])
}

@MainActor
@Test func failureToEnableOneReconnectedDisplayStillEnablesTheOthersAndSurfacesTheError() {
    let setup = Setup(connected: [main, dell.outOfArrangement, lg.outOfArrangement])
    setup.powerSwitch.failingIDs = [dell.id]

    #expect(throws: SwitchFailure.self) { try setup.handle() }

    #expect(setup.powerSwitch.enabledIDs == [lg.id])
    #expect(setup.powerSwitch.disabledIDs.isEmpty)
}

@MainActor
@Test func failedRescueSurfacesTheErrorAndKeepsTheDisplayRemembered() {
    let setup = Setup(connected: [main.outOfArrangement], disabled: [main.id])
    setup.powerSwitch.failingIDs = [main.id]

    #expect(throws: SwitchFailure.self) { try setup.handle() }

    #expect(setup.memory.disabledIDs() == [main.id])
    #expect(setup.state(of: main.id) == .disabled)
}
