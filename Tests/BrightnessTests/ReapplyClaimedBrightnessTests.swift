import DisplayKernel
import Testing
@testable import Brightness

@MainActor
private struct Setup {
    let hardware: FakeHardware
    let claims: FakeBrightnessClaims
    let reapply: ReapplyClaimedBrightness

    init(
        levels: [DisplayID: BrightnessLevel] = [:],
        claims: [DisplayID: BrightnessClaim] = [:],
        order: [DisplayID]? = nil
    ) {
        hardware = FakeHardware(controllable: [mainDisplay, dell, lg], levels: levels)
        self.claims = FakeBrightnessClaims(claims, order: order)
        reapply = ReapplyClaimedBrightness(hardware: hardware, claims: self.claims)
    }
}

@MainActor
@Test func aDisplayThatStillHoldsItsOwnLevelIsCommandedTheAppsLevel() throws {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.4)],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))])

    try setup.reapply()

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.7), id: dell)])
    #expect(
        setup.claims.claim(for: dell)
            == BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)))
}

@MainActor
@Test func theMainDisplayIsBroughtBackToTheAppsLastLevelToo() throws {
    let setup = Setup(
        levels: [mainDisplay: BrightnessLevel(0.2)],
        claims: [mainDisplay: BrightnessClaim(own: BrightnessLevel(0.2), app: BrightnessLevel(0.9))])

    try setup.reapply()

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.9), id: mainDisplay)])
}

@MainActor
@Test func aDisplayChangedWhileTheAppWasNotRunningIsAdoptedAndNotCommanded() throws {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.55)],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))])

    try setup.reapply()

    #expect(setup.hardware.commands.isEmpty)
    #expect(
        setup.claims.claim(for: dell)
            == BrightnessClaim(own: BrightnessLevel(0.55), app: BrightnessLevel(0.55)))
}

@MainActor
@Test func aDisplayWithinOneHundredthOfItsOwnLevelCountsAsUnchanged() throws {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.505)],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.5), app: BrightnessLevel(0.7))])

    try setup.reapply()

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.7), id: dell)])
}

@MainActor
@Test func aDisplayWithinOneHundredthBelowItsOwnLevelCountsAsUnchanged() throws {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.495)],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.5), app: BrightnessLevel(0.7))])

    try setup.reapply()

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.7), id: dell)])
}

@MainActor
@Test func aSingleDdcStepAwayFromItsOwnLevelCountsAsUnchanged() throws {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.41)],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))])

    try setup.reapply()

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.7), id: dell)])
}

@MainActor
@Test func aFineKeyStepAwayFromItsOwnLevelIsTreatedAsChanged() throws {
    let stepped = BrightnessLevel(0.5 + 1.0 / 64)
    let setup = Setup(
        levels: [dell: stepped],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.5), app: BrightnessLevel(0.7))])

    try setup.reapply()

    #expect(setup.hardware.commands.isEmpty)
    #expect(setup.claims.claim(for: dell) == BrightnessClaim(own: stepped, app: stepped))
}

@MainActor
@Test func aDisplayMoreThanOneHundredthAwayIsTreatedAsChanged() throws {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.52)],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.5), app: BrightnessLevel(0.7))])

    try setup.reapply()

    #expect(setup.hardware.commands.isEmpty)
    #expect(
        setup.claims.claim(for: dell)
            == BrightnessClaim(own: BrightnessLevel(0.52), app: BrightnessLevel(0.52)))
}

@MainActor
@Test func aDisplayWithNoRecordIsNeitherCommandedNorRecorded() throws {
    let setup = Setup(
        levels: [
            mainDisplay: BrightnessLevel(0.4),
            dell: BrightnessLevel(0.4),
            lg: BrightnessLevel(0.4),
        ],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))])

    try setup.reapply()

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.7), id: dell)])
    #expect(setup.claims.claim(for: mainDisplay) == nil)
    #expect(setup.claims.claim(for: lg) == nil)
    #expect(setup.claims.remembered.isEmpty)
}

@MainActor
@Test func everyClaimedDisplayIsHandledInItsOwnWay() throws {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.9)],
        claims: [
            dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)),
            lg: BrightnessClaim(own: BrightnessLevel(0.6), app: BrightnessLevel(0.3)),
        ],
        order: [lg, dell])

    try setup.reapply()

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.7), id: dell)])
    #expect(
        setup.claims.claim(for: lg)
            == BrightnessClaim(own: BrightnessLevel(0.9), app: BrightnessLevel(0.9)))
}

@MainActor
@Test func noRecordsMeansNothingIsCommanded() throws {
    let setup = Setup(levels: [mainDisplay: BrightnessLevel(0.4)])

    try setup.reapply()

    #expect(setup.hardware.commands.isEmpty)
    #expect(setup.claims.remembered.isEmpty)
}

@MainActor
@Test func aDisplayAdoptedAtLaunchIsNeverPutBackToTheAppsOldLevel() throws {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.55)],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))])
    let release = ReleaseHardwareBrightness(hardware: setup.hardware, claims: setup.claims)

    try setup.reapply()
    release()

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.55), id: dell)])
}

@MainActor
@Test func aDisplayStillHoldingTheAppsLevelIsLeftUntouchedAndCommandsNothing() throws {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.7)],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))])

    try setup.reapply()

    #expect(setup.hardware.commands.isEmpty)
    #expect(setup.claims.remembered.isEmpty)
    #expect(
        setup.claims.claim(for: dell)
            == BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)))
}

@MainActor
@Test func aDisplayWithinOneHundredthOfTheAppsLevelCountsAsHoldingIt() throws {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.705)],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))])

    try setup.reapply()

    #expect(setup.hardware.commands.isEmpty)
    #expect(setup.claims.remembered.isEmpty)
}

@MainActor
@Test func runningTheRuleTwiceCommandsTheLevelOnlyOnceAndKeepsTheRecord() throws {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.4)],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))])

    try setup.reapply()
    try setup.reapply()

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.7), id: dell)])
    #expect(setup.claims.remembered.isEmpty)
    #expect(
        setup.claims.claim(for: dell)
            == BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)))
}

@MainActor
@Test func aDisplayStillAtTheAppsLevelAfterACrashIsKeptAndReleasedToItsOwnLevel() throws {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.7)],
        claims: [dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7))])
    let release = ReleaseHardwareBrightness(hardware: setup.hardware, claims: setup.claims)

    try setup.reapply()
    release()

    #expect(
        setup.hardware.commands == [Command(level: BrightnessLevel(0.4), id: dell)])
}

@MainActor
@Test func hardwareFailureOnOneClaimedDisplayDoesNotStopTheOthers() {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.7)],
        claims: [
            dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)),
            lg: BrightnessClaim(own: BrightnessLevel(0.7), app: BrightnessLevel(0.3)),
        ])
    setup.hardware.failures[dell] = DisplayFailure(id: dell)

    #expect(throws: DisplayFailure.self) { try setup.reapply() }

    #expect(setup.hardware.commands == [Command(level: BrightnessLevel(0.3), id: lg)])
}

@MainActor
@Test func theFirstClaimErrorIsRethrownAtTheEnd() {
    let setup = Setup(
        levels: [dell: BrightnessLevel(0.4), lg: BrightnessLevel(0.7)],
        claims: [
            dell: BrightnessClaim(own: BrightnessLevel(0.4), app: BrightnessLevel(0.7)),
            lg: BrightnessClaim(own: BrightnessLevel(0.7), app: BrightnessLevel(0.3)),
        ])
    setup.hardware.failures[dell] = DisplayFailure(id: dell)
    setup.hardware.failures[lg] = DisplayFailure(id: lg)

    #expect(throws: DisplayFailure(id: dell)) { try setup.reapply() }
}
