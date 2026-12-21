import DisplayKernel
import Testing
@testable import Brightness

@MainActor
private struct Setup {
    let hardware: FakeHardware
    let claims: FakeBrightnessClaims
    let claimed: ClaimedHardwareBrightness

    init(
        controllable: Set<DisplayID> = [mainDisplay, dell, lg],
        levels: [DisplayID: BrightnessLevel] = [:],
        claims: [DisplayID: BrightnessClaim] = [:]
    ) {
        hardware = FakeHardware(controllable: controllable, levels: levels)
        self.claims = FakeBrightnessClaims(claims)
        claimed = ClaimedHardwareBrightness(hardware: hardware, claims: self.claims)
    }
}

@MainActor
@Test func theFirstCommandOnADisplayWithNoRecordCapturesTheLevelItHadAsOwn() throws {
    let setup = Setup(levels: [dell: BrightnessLevel(0.4)])

    try setup.claimed.set(BrightnessLevel(0.7), for: dell)

    #expect(
        setup.claims.claim(for: dell)
            == BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)))
    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.7), id: dell)])
}

@MainActor
@Test func aLaterCommandOnTheSameDisplayOnlyMovesTheAppLevel() throws {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.7)],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))])

    try setup.claimed.set(BrightnessLevel(0.9), for: dell)

    #expect(
        setup.claims.claim(for: dell)
            == BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.9)))
}

@MainActor
@Test func everyDisplayKeepsItsOwnRecord() throws {
    let setup = Setup(levels: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.6)])

    try setup.claimed.set(BrightnessLevel(0.7), for: dell)
    try setup.claimed.set(BrightnessLevel(0.8), for: lg)

    #expect(
        setup.claims.claim(for: dell)
            == BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)))
    #expect(
        setup.claims.claim(for: lg)
            == BrightnessClaim(own: BrightnessLevel(0.6), app: BrightnessLevel(0.8)))
}

@MainActor
@Test func aDisplayTheAppNeverCommandedHasNoRecord() throws {
    let setup = Setup(levels: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.6)])

    try setup.claimed.set(BrightnessLevel(0.7), for: dell)

    #expect(setup.claims.claim(for: lg) == nil)
    #expect(setup.claims.claimedDisplayIDs() == [dell])
}

@MainActor
@Test func aDisplayWhoseOwnLevelCannotBeReadIsCommandedButNotRecorded() throws {
    let setup = Setup()

    try setup.claimed.set(BrightnessLevel(0.7), for: dell)

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.7), id: dell)])
    #expect(setup.claims.claim(for: dell) == nil)

    setup.hardware.levels[dell] = nil
    try setup.claimed.set(BrightnessLevel(0.9), for: dell)

    #expect(setup.claims.claim(for: dell) == nil)
    #expect(setup.claims.remembered.isEmpty)
}

@MainActor
@Test func aFailedCommandRethrowsTheHardwareErrorAndLeavesTheRecordUntouched() throws {
    let fresh = Setup(levels: [dell: BrightnessLevel(0.4)])
    fresh.hardware.failures[dell] = DisplayFailure(id: dell)

    #expect(throws: DisplayFailure(id: dell)) {
        try fresh.claimed.set(BrightnessLevel(0.7), for: dell)
    }

    #expect(fresh.claims.claim(for: dell) == nil)
    #expect(fresh.claims.remembered.isEmpty)

    let owned = Setup(
        levels: [dell: BrightnessLevel(0.4)],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))])
    owned.hardware.failures[dell] = DisplayFailure(id: dell)

    #expect(throws: DisplayFailure(id: dell)) {
        try owned.claimed.set(BrightnessLevel(0.9), for: dell)
    }

    #expect(
        owned.claims.claim(for: dell)
            == BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)))
}

@MainActor
@Test func controllabilityAndLevelAreForwardedToTheWrappedHardware() {
    let setup = Setup(
        controllable: [dell],
        levels: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.6)])

    #expect(setup.claimed.isControllable(dell))
    #expect(!setup.claimed.isControllable(lg))
    #expect(setup.claimed.level(of: dell) == BrightnessLevel(0.4))
    #expect(setup.claimed.level(of: lg) == BrightnessLevel(0.6))
    #expect(setup.claimed.level(of: mainDisplay) == nil)
}
