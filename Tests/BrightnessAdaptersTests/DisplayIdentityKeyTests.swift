import DisplayKernel
import Testing
@testable import BrightnessAdapters

private typealias Reading = DisplayIdentityKey.Reading

private let dellReading: Reading = (builtin: false, vendor: 4268, model: 41000, serial: 111, uuid: nil)
private let mainReading: Reading = (builtin: true, vendor: 1552, model: 40000, serial: 0, uuid: nil)

@Suite struct DisplayIdentityKeyTests {
    @Test func theMainDisplayHasTheKeyBuiltin() {
        let key = DisplayIdentityKey(read: { _ in mainReading })

        #expect(key.key(for: DisplayID(1)) == "builtin")
    }

    @Test func anExternalDisplayKeyIsVendorModelAndSerialJoinedByDashes() {
        let key = DisplayIdentityKey(read: { _ in dellReading })

        #expect(key.key(for: DisplayID(4)) == "4268-41000-111")
    }

    @Test func aZeroSerialWithoutAUUIDIsPartOfTheKeyAsZero() {
        let key = DisplayIdentityKey(read: { _ in (builtin: false, vendor: 4268, model: 41000, serial: 0, uuid: nil) })

        #expect(key.key(for: DisplayID(4)) == "4268-41000-0")
    }

    @Test func aZeroSerialWithAUUIDAddsTheUUIDToTheKey() {
        let key = DisplayIdentityKey(read: { _ in (builtin: false, vendor: 4268, model: 41000, serial: 0, uuid: "AAAA-1111") })

        #expect(key.key(for: DisplayID(4)) == "4268-41000-0-AAAA-1111")
    }

    @Test func twoExternalDisplaysWithSerialZeroAndDifferentUUIDsGetDifferentKeys() {
        let key = DisplayIdentityKey(read: { id in
            (builtin: false, vendor: 4268, model: 41000, serial: 0, uuid: id == DisplayID(4) ? "AAAA" : "BBBB")
        })

        #expect(key.key(for: DisplayID(4)) != key.key(for: DisplayID(5)))
    }

    @Test func theSameUUIDUnderTwoDisplayIDsGivesTheSameKey() {
        let key = DisplayIdentityKey(read: { _ in (builtin: false, vendor: 4268, model: 41000, serial: 0, uuid: "AAAA") })

        #expect(key.key(for: DisplayID(4)) == key.key(for: DisplayID(9)))
    }

    @Test func aNonZeroSerialIgnoresTheUUID() {
        let first = DisplayIdentityKey(read: { _ in (builtin: false, vendor: 4268, model: 41000, serial: 111, uuid: "AAAA") })
        let second = DisplayIdentityKey(read: { _ in (builtin: false, vendor: 4268, model: 41000, serial: 111, uuid: "BBBB") })

        #expect(first.key(for: DisplayID(4)) == "4268-41000-111")
        #expect(first.key(for: DisplayID(4)) == second.key(for: DisplayID(4)))
    }

    @Test func theSameIdentityUnderTwoDisplayIDsGivesTheSameKey() {
        let key = DisplayIdentityKey(read: { _ in dellReading })

        #expect(key.key(for: DisplayID(4)) == key.key(for: DisplayID(9)))
    }

    @Test func twoExternalDisplaysOfTheSameModelWithDifferentSerialsGetDifferentKeys() {
        let key = DisplayIdentityKey(read: { id in
            (builtin: false, vendor: 4268, model: 41000, serial: id == DisplayID(4) ? 111 : 222, uuid: nil)
        })

        #expect(key.key(for: DisplayID(4)) != key.key(for: DisplayID(5)))
    }

    @Test func theMainDisplayKeyIgnoresTheVendorModelSerialAndUUID() {
        let first = DisplayIdentityKey(read: { _ in (builtin: true, vendor: 1, model: 2, serial: 3, uuid: "AAAA") })
        let second = DisplayIdentityKey(read: { _ in (builtin: true, vendor: 9, model: 8, serial: 7, uuid: nil) })

        #expect(first.key(for: DisplayID(1)) == second.key(for: DisplayID(1)))
    }

    @Test func theKeyIsReadForTheDisplayIDItIsAskedAbout() {
        let key = DisplayIdentityKey(read: { id in
            id == DisplayID(4) ? dellReading : mainReading
        })

        #expect(key.key(for: DisplayID(4)) == "4268-41000-111")
        #expect(key.key(for: DisplayID(1)) == "builtin")
    }
}
