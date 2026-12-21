import DisplayKernel
import Testing
@testable import Brightness

@MainActor
private struct Setup {
    let hardware: FakeHardware
    let claims: FakeBrightnessClaims
    let release: ReleaseHardwareBrightness

    init(
        claims: [DisplayID: BrightnessClaim] = [:],
        order: [DisplayID]? = nil,
        levels: [DisplayID: BrightnessLevel] = [:],
        controllable: Set<DisplayID> = [mainDisplay, dell, lg]
    ) {
        hardware = FakeHardware(controllable: controllable, levels: levels)
        self.claims = FakeBrightnessClaims(claims, order: order)
        release = ReleaseHardwareBrightness(hardware: hardware, claims: self.claims)
    }
}

@MainActor
@Test func quittingCommandsEveryClaimedDisplayTheLevelItHadBeforeTheAppTookItOver() {
    let setup = Setup(
        claims: [
            mainDisplay: BrightnessClaim(own: BrightnessLevel(0.9), app: BrightnessLevel(0.3)),
            dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)),
        ],
        order: [mainDisplay, dell])

    setup.release()

    #expect(
        setup.hardware.commands == [
            Command(level: BrightnessLevel(0.9), id: mainDisplay),
            Command(level: BrightnessLevel(0.4), id: dell),
        ])
}

@MainActor
@Test func aReleaseNeverMovesTheAppsLastLevel() {
    let setup = Setup(claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))])

    setup.release()

    #expect(
        setup.claims.claim(for: dell)
            == BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)))
    #expect(setup.claims.remembered.isEmpty)
}

@MainActor
@Test func aReleaseFailureOnOneDisplayDoesNotStopTheOthers() {
    let setup = Setup(
        claims: [
            dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)),
            lg: BrightnessClaim(own: BrightnessLevel(0.6), app: BrightnessLevel(0.3)),
        ],
        order: [dell, lg])
    setup.hardware.failures[dell] = PortFailure()

    setup.release()

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.6), id: lg)])
}

@MainActor
@Test func aReleaseFailureIsNeverReportedAndLeavesTheRecordAlone() {
    let setup = Setup(claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))])
    setup.hardware.failure = PortFailure()

    setup.release()

    #expect(setup.hardware.commands.isEmpty)
    #expect(setup.claims.claim(for: dell)?.own == BrightnessLevel(0.4))
}

@MainActor
@Test func aDisplayWithNoRecordIsLeftAloneAtQuit() {
    let setup = Setup(
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))],
        levels: [lg: BrightnessLevel(0.6)])

    setup.release()

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.4), id: dell)])
    #expect(setup.claims.claimedDisplayIDs() == [dell])
}

@MainActor
@Test func quittingWithoutAnyRecordCommandsNothing() {
    let setup = Setup(levels: [mainDisplay: BrightnessLevel(0.5)])

    setup.release()

    #expect(setup.hardware.commands.isEmpty)
    #expect(setup.claims.remembered.isEmpty)
}

@MainActor
@Test func theWholeCycleEndsWhereTheAppLeftOff() throws {
    let hardware = FakeHardware(controllable: [mainDisplay], levels: [mainDisplay: BrightnessLevel(0.2)])
    let claims = FakeBrightnessClaims()
    let claimed = ClaimedHardwareBrightness(hardware: hardware, claims: claims)
    let release = ReleaseHardwareBrightness(hardware: hardware, claims: claims)
    let reapply = ReapplyClaimedBrightness(hardware: hardware, claims: claims)

    try claimed.set(BrightnessLevel(0.8), for: mainDisplay)
    release()
    try reapply()

    #expect(
        hardware.commands == [
            Command(level: BrightnessLevel(0.8), id: mainDisplay),
            Command(level: BrightnessLevel(0.2), id: mainDisplay),
            Command(level: BrightnessLevel(0.8), id: mainDisplay),
        ])
}
