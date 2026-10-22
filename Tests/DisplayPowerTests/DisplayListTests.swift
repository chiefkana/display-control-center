import DisplayKernel
import Testing
@testable import DisplayPower

@MainActor
@Test func listsEveryConnectedDisplayWithItsDetails() {
    let setup = makeList(connected: [main, dell])

    let entries = setup.list.entries()

    #expect(entries.map(\.display) == [main, dell])
}

@MainActor
@Test func displaysNotRememberedAsDisabledAreEnabled() {
    let setup = makeList(connected: [main, dell])

    #expect(setup.list.entries().map(\.state) == [.enabled, .enabled])
}

@MainActor
@Test func disabledDisplayStaysListedAsDisabled() {
    let setup = makeList(connected: [main, dell], disabled: [dell.id])

    let entries = setup.list.entries()

    #expect(entries == [
        DisplayEntry(display: main, state: .enabled),
        DisplayEntry(display: dell, state: .disabled),
    ])
    #expect(setup.memory.disabledIDs() == [dell.id])
}

@MainActor
@Test func unpluggingAnEnabledDisplayRemovesItsEntry() {
    let setup = makeList(connected: [main, dell])
    setup.catalog.displays = [main]

    #expect(setup.list.entries().map(\.display) == [main])
}

@MainActor
@Test func unpluggingADisabledDisplayRemovesItsEntry() {
    let setup = makeList(connected: [main, dell], disabled: [dell.id])
    setup.catalog.displays = [main]

    #expect(setup.list.entries().map(\.display) == [main])
}

@MainActor
@Test func listingEntriesNeverForgetsAnUnpluggedDisabledDisplay() {
    let setup = makeList(connected: [main, dell], disabled: [dell.id])
    setup.catalog.displays = [main]

    _ = setup.list.entries()

    #expect(setup.memory.disabledIDs() == [dell.id])
}

@MainActor
@Test func forgettingUnpluggedDisplaysForgetsAnUnpluggedDisabledDisplay() {
    let setup = makeList(connected: [main, dell], disabled: [dell.id])
    setup.catalog.displays = [main]

    setup.list.forgetUnplugged()

    #expect(setup.memory.disabledIDs().isEmpty)
}

@MainActor
@Test func disabledDisplayPluggedBackInIsEnabled() {
    let setup = makeList(connected: [main, dell], disabled: [dell.id])
    setup.catalog.displays = [main]
    setup.list.forgetUnplugged()
    setup.catalog.displays = [main, dell]

    let entries = setup.list.entries()

    #expect(entries.last == DisplayEntry(display: dell, state: .enabled))
}

@MainActor
@Test func forgettingUnpluggedDisplaysKeepsOtherDisabledDisplaysDisabled() {
    let setup = makeList(connected: [main, dell, lg], disabled: [dell.id, lg.id])
    setup.catalog.displays = [main, lg]

    setup.list.forgetUnplugged()

    #expect(setup.memory.disabledIDs() == [lg.id])
    #expect(setup.list.entries().last == DisplayEntry(display: lg, state: .disabled))
}
