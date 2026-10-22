import DisplayKernel
import DisplayPower

@MainActor
public final class KnownDisplayRecordIDs: KnownDisplayIDs {
    private let memory: KnownDisplayMemory

    public init(memory: KnownDisplayMemory = UserDefaultsKnownDisplayMemory()) {
        self.memory = memory
    }

    public func knownIDs() -> [DisplayID] {
        var seen = Set<DisplayID>()
        return memory.records().map(\.id).filter { seen.insert($0).inserted }
    }
}
