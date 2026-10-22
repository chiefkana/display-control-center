import DisplayKernel
@testable import DisplayPower

let main = ConnectedDisplay(
    id: DisplayID(1), name: "Built-in", kind: .main, resolution: Resolution(width: 3024, height: 1964))
let dell = ConnectedDisplay(
    id: DisplayID(2), name: "Dell U2723QE", kind: .external, resolution: Resolution(width: 3840, height: 2160))
let lg = ConnectedDisplay(
    id: DisplayID(3), name: "LG UltraFine", kind: .external, resolution: Resolution(width: 5120, height: 2880))

final class FakeCatalog: DisplayCatalog {
    var displays: [ConnectedDisplay]

    init(_ displays: [ConnectedDisplay]) {
        self.displays = displays
    }

    func connectedDisplays() -> [ConnectedDisplay] { displays }
}

final class FakeMemory: DisabledDisplayMemory {
    var ids: Set<DisplayID>

    init(disabled ids: Set<DisplayID> = []) {
        self.ids = ids
    }

    func disabledIDs() -> Set<DisplayID> { ids }
    func remember(_ id: DisplayID) { ids.insert(id) }
    func forget(_ id: DisplayID) { ids.remove(id) }
}

struct SwitchFailure: Error, Equatable {}

final class FakePowerSwitch: DisplayPowerSwitch {
    var enabledIDs: [DisplayID] = []
    var disabledIDs: [DisplayID] = []
    var failure: SwitchFailure?

    func enable(_ id: DisplayID) throws {
        if let failure { throw failure }
        enabledIDs.append(id)
    }

    func disable(_ id: DisplayID) throws {
        if let failure { throw failure }
        disabledIDs.append(id)
    }
}

@MainActor
func makeList(
    connected: [ConnectedDisplay], disabled: Set<DisplayID> = []
) -> (list: DisplayList, catalog: FakeCatalog, memory: FakeMemory) {
    let catalog = FakeCatalog(connected)
    let memory = FakeMemory(disabled: disabled)
    return (DisplayList(catalog: catalog, memory: memory), catalog, memory)
}
