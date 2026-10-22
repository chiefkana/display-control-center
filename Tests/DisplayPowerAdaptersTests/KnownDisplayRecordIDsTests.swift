import DisplayKernel
import DisplayPowerAdapters
import Foundation
import Testing

@MainActor
@Suite struct KnownDisplayRecordIDsTests {
    @Test func listsTheIdOfEveryRememberedDisplay() {
        let memory = freshMemory()
        memory.remember(Sample.knownDell(id: 4))

        #expect(KnownDisplayRecordIDs(memory: memory).knownIDs() == [DisplayID(4)])
    }

    @Test func listsAnIdSharedByTwoRecordsOnce() {
        let memory = freshMemory()
        memory.remember(Sample.knownDell(id: 4))
        memory.remember(Sample.knownDell(id: 4, identity: DisplayIdentity(vendor: 1, model: 2, serial: 3)))

        #expect(KnownDisplayRecordIDs(memory: memory).knownIDs() == [DisplayID(4)])
    }

    private func freshMemory() -> UserDefaultsKnownDisplayMemory {
        let name = "KnownDisplayRecordIDsTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return UserDefaultsKnownDisplayMemory(defaults: defaults)
    }
}
