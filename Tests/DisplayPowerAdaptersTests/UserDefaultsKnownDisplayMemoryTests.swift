import DisplayPowerAdapters
import Foundation
import Testing

@Suite struct UserDefaultsKnownDisplayMemoryTests {
    private func freshDefaults() -> UserDefaults {
        let name = "KnownDisplayMemoryTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func rememberedDisplayIsReadBackByANewInstance() {
        let defaults = freshDefaults()
        UserDefaultsKnownDisplayMemory(defaults: defaults).remember(Sample.knownDell())

        let reread = UserDefaultsKnownDisplayMemory(defaults: defaults).records()

        #expect(reread == [Sample.knownDell()])
    }

    @Test func rememberingSameIdentityReplacesItsRecord() {
        let memory = UserDefaultsKnownDisplayMemory(defaults: freshDefaults())
        memory.remember(Sample.knownDell(id: 4))
        memory.remember(Sample.knownDell(id: 9))

        #expect(memory.records() == [Sample.knownDell(id: 9)])
    }

    @Test func displaysWithDifferentSerialsAreKeptSeparately() {
        let memory = UserDefaultsKnownDisplayMemory(defaults: freshDefaults())
        memory.remember(Sample.knownDell())
        memory.remember(Sample.knownDell(id: 5, identity: Sample.secondDellIdentity))

        #expect(Set(memory.records()).count == 2)
    }

    @Test func mainAndExternalKindsSurvivePersistence() {
        let memory = UserDefaultsKnownDisplayMemory(defaults: freshDefaults())
        memory.remember(Sample.knownMain)

        #expect(memory.records().first?.kind == .main)
    }
}
