import DisplayKernel
import Testing
@testable import DisplayPower

private let main = ConnectedDisplay(
    id: DisplayID(1), name: "Built-in", kind: .main, resolution: Resolution(width: 3024, height: 1964))
private let dell = ConnectedDisplay(
    id: DisplayID(2), name: "Dell U2723QE", kind: .external, resolution: Resolution(width: 3840, height: 2160))
private let lg = ConnectedDisplay(
    id: DisplayID(3), name: "LG UltraFine", kind: .external, resolution: Resolution(width: 5120, height: 2880))

private final class FakeCatalog: DisplayCatalog {
    var displays: [ConnectedDisplay]

    init(_ displays: [ConnectedDisplay]) {
        self.displays = displays
    }

    func connectedDisplays() -> [ConnectedDisplay] { displays }
}

private final class FakeMemory: DisabledDisplayMemory {
    var ids: Set<DisplayID>

    init(disabled ids: Set<DisplayID> = []) {
        self.ids = ids
    }

    func disabledIDs() -> Set<DisplayID> { ids }
    func remember(_ id: DisplayID) { ids.insert(id) }
    func forget(_ id: DisplayID) { ids.remove(id) }
}

@MainActor
private func makeList(
    connected: [ConnectedDisplay], disabled: Set<DisplayID> = []
) -> (list: DisplayList, catalog: FakeCatalog, memory: FakeMemory) {
    let catalog = FakeCatalog(connected)
    let memory = FakeMemory(disabled: disabled)
    return (DisplayList(catalog: catalog, memory: memory), catalog, memory)
}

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
