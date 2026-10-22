import DisplayKernel
import DisplayPower

public final class InMemoryDisabledDisplayMemory: DisabledDisplayMemory {
    private var ids: [DisplayID] = []

    public init() {}

    public func disabledIDs() -> [DisplayID] { ids }

    public func remember(_ id: DisplayID) {
        forget(id)
        ids.append(id)
    }

    public func forget(_ id: DisplayID) { ids.removeAll { $0 == id } }
}
