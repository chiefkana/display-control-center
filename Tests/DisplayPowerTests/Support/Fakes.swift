import DisplayKernel
@testable import DisplayPower

let main = ConnectedDisplay(
    id: DisplayID(1), name: "Built-in", kind: .main, resolution: Resolution(width: 3024, height: 1964),
    isInArrangement: true)
let dell = ConnectedDisplay(
    id: DisplayID(2), name: "Dell U2723QE", kind: .external, resolution: Resolution(width: 3840, height: 2160),
    isInArrangement: true)
let lg = ConnectedDisplay(
    id: DisplayID(3), name: "LG UltraFine", kind: .external, resolution: Resolution(width: 5120, height: 2880),
    isInArrangement: true)

extension ConnectedDisplay {
    var outOfArrangement: ConnectedDisplay {
        ConnectedDisplay(id: id, name: name, kind: kind, resolution: resolution, isInArrangement: false)
    }
}

final class FakeCatalog: DisplayCatalog {
    var displays: [ConnectedDisplay]

    init(_ displays: [ConnectedDisplay]) {
        self.displays = displays
    }

    func connectedDisplays() -> [ConnectedDisplay] { displays }
}

final class FakeMemory: DisabledDisplayMemory {
    var ids: [DisplayID]

    init(disabled ids: [DisplayID] = []) {
        self.ids = ids
    }

    func disabledIDs() -> [DisplayID] { ids }

    func remember(_ id: DisplayID) {
        forget(id)
        ids.append(id)
    }

    func forget(_ id: DisplayID) { ids.removeAll { $0 == id } }
}

final class FakeKnownDisplayIDs: KnownDisplayIDs {
    var ids: [DisplayID]

    init(_ ids: [DisplayID] = []) {
        self.ids = ids
    }

    func knownIDs() -> [DisplayID] { ids }
}

struct SwitchFailure: Error, Equatable {}

final class FakePowerSwitch: DisplayPowerSwitch {
    var enabledIDs: [DisplayID] = []
    var disabledIDs: [DisplayID] = []
    var failingIDs: Set<DisplayID> = []

    func enable(_ id: DisplayID) throws {
        if failingIDs.contains(id) { throw SwitchFailure() }
        enabledIDs.append(id)
    }

    func disable(_ id: DisplayID) throws {
        if failingIDs.contains(id) { throw SwitchFailure() }
        disabledIDs.append(id)
    }
}

@MainActor
func makeList(
    connected: [ConnectedDisplay], disabled: [DisplayID] = []
) -> (list: DisplayList, catalog: FakeCatalog, memory: FakeMemory) {
    let catalog = FakeCatalog(connected)
    let memory = FakeMemory(disabled: disabled)
    return (DisplayList(catalog: catalog, memory: memory), catalog, memory)
}
