import Testing
@testable import DisplayPowerApp

@MainActor
@Test func aNewModelStartsWithLaunchAtLoginOffAndAsksNothing() {
    let setup = Setup()

    #expect(setup.model.isLaunchAtLoginEnabled == false)
    #expect(setup.launchAtLogin.requestedValues.isEmpty)
}

@MainActor
@Test func turningLaunchAtLoginOnAsksTheLoginItemToEnableAndReportsOn() {
    let setup = Setup()
    setup.model.refresh()

    setup.model.setLaunchAtLogin(true)

    #expect(setup.launchAtLogin.requestedValues == [true])
    #expect(setup.model.isLaunchAtLoginEnabled == true)
    #expect(setup.model.errorMessage == nil)
}

@MainActor
@Test func turningLaunchAtLoginOffAsksTheLoginItemToDisableAndReportsOff() {
    let setup = Setup()
    setup.launchAtLogin.isEnabled = true
    setup.model.refresh()

    setup.model.setLaunchAtLogin(false)

    #expect(setup.launchAtLogin.requestedValues == [false])
    #expect(setup.model.isLaunchAtLoginEnabled == false)
}

@MainActor
@Test func aFailedLaunchAtLoginEnableShowsAnErrorAndKeepsItOff() {
    let setup = Setup()
    setup.launchAtLogin.failsChange = true
    setup.model.refresh()

    setup.model.setLaunchAtLogin(true)

    #expect(setup.model.errorMessage != nil)
    #expect(setup.model.isLaunchAtLoginEnabled == false)
}

@MainActor
@Test func aFailedLaunchAtLoginDisableShowsAnErrorAndKeepsItOn() {
    let setup = Setup()
    setup.launchAtLogin.isEnabled = true
    setup.launchAtLogin.failsChange = true
    setup.model.refresh()

    setup.model.setLaunchAtLogin(false)

    #expect(setup.model.errorMessage != nil)
    #expect(setup.model.isLaunchAtLoginEnabled == true)
}

@MainActor
@Test func refreshPicksUpALaunchAtLoginChangeMadeOutsideTheApp() {
    let setup = Setup()
    setup.model.refresh()
    setup.launchAtLogin.isEnabled = true

    setup.model.refresh()

    #expect(setup.model.isLaunchAtLoginEnabled == true)
}

@MainActor
@Test func refreshPicksUpALaunchAtLoginDisabledOutsideTheApp() {
    let setup = Setup()
    setup.launchAtLogin.isEnabled = true
    setup.model.refresh()
    setup.launchAtLogin.isEnabled = false

    setup.model.refresh()

    #expect(setup.model.isLaunchAtLoginEnabled == false)
}

@MainActor
@Test func everyLaunchAtLoginChangeIncrementsTheRevisionByOne() {
    let setup = Setup()
    setup.model.refresh()
    let initialRevision = setup.model.launchAtLoginRevision

    setup.model.setLaunchAtLogin(true)
    #expect(setup.model.launchAtLoginRevision == initialRevision + 1)
    setup.model.setLaunchAtLogin(false)

    #expect(setup.model.launchAtLoginRevision == initialRevision + 2)
}

@MainActor
@Test func aFailedLaunchAtLoginChangeStillIncrementsTheRevisionWhileTheValueStaysTheSame() {
    let setup = Setup()
    setup.launchAtLogin.failsChange = true
    setup.model.refresh()
    let initialRevision = setup.model.launchAtLoginRevision

    setup.model.setLaunchAtLogin(true)

    #expect(setup.model.isLaunchAtLoginEnabled == false)
    #expect(setup.model.launchAtLoginRevision == initialRevision + 1)
}
