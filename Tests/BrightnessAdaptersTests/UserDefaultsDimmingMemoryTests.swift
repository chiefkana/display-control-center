import Brightness
import DisplayKernel
import Foundation
import Testing
@testable import BrightnessAdapters

@MainActor
@Suite struct UserDefaultsDimmingMemoryTests {
    private let suiteName = "screen-control.dimming-tests.\(UUID().uuidString)"
    private let defaults: UserDefaults
    private let main = DisplayID(1)
    private let dell = DisplayID(4)
    private let replugged = DisplayID(9)

    init() throws {
        defaults = try #require(UserDefaults(suiteName: suiteName))
    }

    private func makeMemory(key: @escaping (DisplayID) -> String = { "display-\($0.rawValue)" }) -> UserDefaultsDimmingMemory {
        UserDefaultsDimmingMemory(defaults: defaults, key: key)
    }

    private func cleanUp() {
        defaults.removePersistentDomain(forName: suiteName)
    }

    @Test func aDisplayWithNoRememberedLevelReadsNil() {
        defer { cleanUp() }

        #expect(makeMemory().level(for: dell) == nil)
    }

    @Test func aRememberedLevelIsReadBack() {
        defer { cleanUp() }
        let memory = makeMemory()

        memory.remember(BrightnessLevel(0.4), for: dell)

        #expect(memory.level(for: dell) == BrightnessLevel(0.4))
    }

    @Test func rememberingAgainOverwritesThePreviousLevel() {
        defer { cleanUp() }
        let memory = makeMemory()
        memory.remember(BrightnessLevel(0.4), for: dell)

        memory.remember(BrightnessLevel(0.7), for: dell)

        #expect(memory.level(for: dell) == BrightnessLevel(0.7))
    }

    @Test func displaysWithDifferentKeysKeepIndependentLevels() {
        defer { cleanUp() }
        let memory = makeMemory()

        memory.remember(BrightnessLevel(0.4), for: dell)
        memory.remember(BrightnessLevel(0.8), for: main)

        #expect(memory.level(for: dell) == BrightnessLevel(0.4))
        #expect(memory.level(for: main) == BrightnessLevel(0.8))
    }

    @Test func twoDisplayIDsWithTheSameKeyShareOneLevelAfterAReplug() {
        defer { cleanUp() }
        let memory = makeMemory { _ in "4268-41000-111" }
        memory.remember(BrightnessLevel(0.35), for: dell)

        #expect(memory.level(for: replugged) == BrightnessLevel(0.35))
    }

    @Test func theKeyClosureReceivesTheDisplayIDItIsAskedAbout() {
        defer { cleanUp() }
        let memory = makeMemory { id in id == DisplayID(4) ? "dell" : "other" }

        memory.remember(BrightnessLevel(0.4), for: dell)

        #expect(memory.level(for: dell) == BrightnessLevel(0.4))
        #expect(memory.level(for: main) == nil)
    }

    @Test func aLevelSurvivesANewInstanceOverTheSameDefaults() {
        defer { cleanUp() }
        makeMemory().remember(BrightnessLevel(0.45), for: dell)

        #expect(makeMemory().level(for: dell) == BrightnessLevel(0.45))
    }

    @Test func levelsAreStoredAsDoublesInOneDictionaryEntryNamedDimmingLevels() {
        defer { cleanUp() }
        let memory = makeMemory { "key-\($0.rawValue)" }

        memory.remember(BrightnessLevel(0.5), for: dell)
        memory.remember(BrightnessLevel(0.25), for: main)

        let stored = defaults.dictionary(forKey: "dimmingLevels") as? [String: Double]
        #expect(stored == ["key-4": 0.5, "key-1": 0.25])
    }

    @Test func storedDataOfTheWrongTypeReadsAsNil() {
        defer { cleanUp() }
        defaults.set("not a dictionary", forKey: "dimmingLevels")

        #expect(makeMemory().level(for: dell) == nil)
    }

    @Test func aStoredValueOfTheWrongTypeReadsAsNil() {
        defer { cleanUp() }
        defaults.set(["display-4": "dark"], forKey: "dimmingLevels")

        #expect(makeMemory().level(for: dell) == nil)
    }

    @Test func rememberingReplacesCorruptStoredData() {
        defer { cleanUp() }
        defaults.set("not a dictionary", forKey: "dimmingLevels")
        let memory = makeMemory()

        memory.remember(BrightnessLevel(0.6), for: dell)

        #expect(memory.level(for: dell) == BrightnessLevel(0.6))
        #expect(defaults.dictionary(forKey: "dimmingLevels") as? [String: Double] == ["display-4": 0.6])
    }

    @Test func rememberingKeepsTheOtherDisplaysWhenTheStoredDataIsValid() {
        defer { cleanUp() }
        let memory = makeMemory()
        memory.remember(BrightnessLevel(0.3), for: main)

        memory.remember(BrightnessLevel(0.6), for: dell)

        #expect(memory.level(for: main) == BrightnessLevel(0.3))
    }
}
