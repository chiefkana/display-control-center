import Brightness
import DisplayKernel
import Foundation
import Testing
@testable import BrightnessAdapters

@MainActor
@Suite struct UserDefaultsBrightnessClaimsTests {
    private let suiteName = "screen-control.claims-tests.\(UUID().uuidString)"
    private let defaults: UserDefaults
    private let main = DisplayID(1)
    private let dell = DisplayID(4)
    private let replugged = DisplayID(9)

    init() throws {
        defaults = try #require(UserDefaults(suiteName: suiteName))
    }

    private func makeClaims(
        key: @escaping (DisplayID) -> String = { "display-\($0.rawValue)" },
        displays: @escaping @MainActor () -> [DisplayID]
    ) -> UserDefaultsBrightnessClaims {
        UserDefaultsBrightnessClaims(defaults: defaults, key: key, displays: displays)
    }

    private func cleanUp() {
        defaults.removePersistentDomain(forName: suiteName)
    }

    @Test func aDisplayWithNoRecordReadsNil() {
        defer { cleanUp() }

        #expect(makeClaims(displays: { [dell] }).claim(for: dell) == nil)
    }

    @Test func aClaimRoundTripsBothItsOwnAndAppLevels() {
        defer { cleanUp() }
        let claims = makeClaims(displays: { [dell] })

        claims.remember(BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.8)), for: dell)

        #expect(claims.claim(for: dell) == BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.8)))
    }

    @Test func rememberingAgainOverwritesThePreviousClaim() {
        defer { cleanUp() }
        let claims = makeClaims(displays: { [dell] })
        claims.remember(BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.8)), for: dell)

        claims.remember(BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.6)), for: dell)

        #expect(claims.claim(for: dell)?.app == BrightnessLevel(0.6))
    }

    @Test func displaysWithDifferentKeysKeepIndependentClaims() {
        defer { cleanUp() }
        let claims = makeClaims(displays: { [dell, main] })

        claims.remember(BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.8)), for: dell)
        claims.remember(BrightnessClaim(own: BrightnessLevel(0.2), app: BrightnessLevel(0.9)), for: main)

        #expect(claims.claim(for: dell)?.own == BrightnessLevel(0.4))
        #expect(claims.claim(for: main)?.own == BrightnessLevel(0.2))
    }

    @Test func aClaimSurvivesANewInstanceOverTheSameDefaults() {
        defer { cleanUp() }
        makeClaims(displays: { [dell] }).remember(BrightnessClaim(own: BrightnessLevel(0.3), app: BrightnessLevel(0.7)), for: dell)

        #expect(makeClaims(displays: { [dell] }).claim(for: dell) == BrightnessClaim(own: BrightnessLevel(0.3), app: BrightnessLevel(0.7)))
    }

    @Test func onlyTheDisplaysThatWereWrittenAreEnumerated() {
        defer { cleanUp() }
        let claims = makeClaims(displays: { [dell, main] })

        claims.remember(BrightnessClaim(own: BrightnessLevel(0.3), app: BrightnessLevel(0.7)), for: dell)
        claims.remember(BrightnessClaim(own: BrightnessLevel(0.1), app: BrightnessLevel(0.5)), for: main)

        #expect(Set(claims.claimedDisplayIDs()) == [dell, main])
    }

    @Test func nothingIsEnumeratedWithoutAnyRecord() {
        defer { cleanUp() }

        #expect(makeClaims(displays: { [dell, main] }).claimedDisplayIDs().isEmpty)
    }

    @Test func twoDisplayIDsWithTheSameKeyShareOneClaimAfterAReplug() {
        defer { cleanUp() }
        let claims = makeClaims(key: { _ in "4268-41000-111" }, displays: { [replugged] })
        claims.remember(BrightnessClaim(own: BrightnessLevel(0.3), app: BrightnessLevel(0.7)), for: dell)

        #expect(claims.claim(for: replugged) == BrightnessClaim(own: BrightnessLevel(0.3), app: BrightnessLevel(0.7)))
    }

    @Test func aDisplayWhoseKeyChangesIsNoLongerFoundUnderItsOldRecord() {
        defer { cleanUp() }
        var key = "identity-a"
        let claims = makeClaims(key: { _ in key }, displays: { [dell] })
        claims.remember(BrightnessClaim(own: BrightnessLevel(0.3), app: BrightnessLevel(0.7)), for: dell)

        key = "identity-b"

        #expect(claims.claim(for: dell) == nil)
    }

    @Test func theKeyClosureReceivesTheDisplayIDItIsAskedAbout() {
        defer { cleanUp() }
        let claims = makeClaims(key: { id in id == DisplayID(4) ? "dell" : "other" }, displays: { [dell, main] })

        claims.remember(BrightnessClaim(own: BrightnessLevel(0.3), app: BrightnessLevel(0.7)), for: dell)

        #expect(claims.claim(for: dell) == BrightnessClaim(own: BrightnessLevel(0.3), app: BrightnessLevel(0.7)))
        #expect(claims.claim(for: main) == nil)
    }

    @Test func aClaimIsEnumeratedUnderTheDisplayIDTheAppNowSees() {
        defer { cleanUp() }
        let claims = makeClaims(key: { _ in "4268-41000-111" }, displays: { [replugged] })
        claims.remember(BrightnessClaim(own: BrightnessLevel(0.3), app: BrightnessLevel(0.7)), for: dell)

        #expect(claims.claimedDisplayIDs() == [replugged])
        #expect(claims.claim(for: replugged) == BrightnessClaim(own: BrightnessLevel(0.3), app: BrightnessLevel(0.7)))
    }

    @Test func aClaimForADisplayTheAppCannotSeeIsKeptButNotEnumerated() {
        defer { cleanUp() }
        let away = makeClaims(displays: { [] })
        away.remember(BrightnessClaim(own: BrightnessLevel(0.3), app: BrightnessLevel(0.7)), for: dell)

        #expect(away.claimedDisplayIDs().isEmpty)

        let back = makeClaims(displays: { [dell] })

        #expect(back.claimedDisplayIDs() == [dell])
        #expect(back.claim(for: dell) == BrightnessClaim(own: BrightnessLevel(0.3), app: BrightnessLevel(0.7)))
    }
}
