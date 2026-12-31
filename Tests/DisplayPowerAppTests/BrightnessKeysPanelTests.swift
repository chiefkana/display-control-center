import DisplayPower
import Testing
@testable import DisplayPowerApp

@MainActor
@Test func launchStartsTheBrightnessKeysAndMirrorsTheirRunningStatus() {
    let setup = Setup(keysStatus: .running)

    setup.model.launch()

    #expect(setup.brightnessKeys.startCount == 1)
    #expect(setup.model.brightnessKeysStatus == .running)
    #expect(setup.model.brightnessKeysMessage == nil)
}

@MainActor
@Test func launchStartsTheBrightnessKeysOnlyAfterTheDisplaysAreRestoredAndTheWatchdogIsRegistered() {
    let setup = Setup(keysStatus: .running)

    setup.model.launch()

    let keysStart = setup.log.events.firstIndex(of: "keys.start")
    #expect(keysStart != nil)
    #expect(setup.log.events.firstIndex(of: "register").map { $0 < keysStart ?? 0 } == true)
}

@MainActor
@Test func launchWithoutAccessibilityShowsThePermissionLine() {
    let setup = Setup(keysStatus: .needsPermission)

    setup.model.launch()

    #expect(setup.model.brightnessKeysStatus == .needsPermission)
    #expect(setup.model.brightnessKeysMessage == "Brightness keys need Accessibility permission. Allow Display Control Center in System Settings > Privacy & Security > Accessibility. If it is already listed, switch it off and on again.")
}

@MainActor
@Test func thePermissionLineNamesTheStaleGrantSoAnAlreadyEnabledAppIsNotADeadEnd() {
    let setup = Setup(keysStatus: .needsPermission)

    setup.model.launch()

    #expect(setup.model.brightnessKeysMessage?.contains("If it is already listed, switch it off and on again.") == true)
}

@MainActor
@Test func aFailedBrightnessKeyServiceShowsItsFailureLine() {
    let setup = Setup(keysStatus: .failed)

    setup.model.launch()

    #expect(setup.model.brightnessKeysStatus == .failed)
    #expect(setup.model.brightnessKeysMessage == "Brightness keys could not start.")
}

@MainActor
@Test func refreshBrightnessKeysAfterAGrantTurnsTheLineOffWithoutARestart() {
    let setup = Setup(keysStatus: .needsPermission)
    setup.model.launch()
    setup.brightnessKeys.grantsOnRefresh = true

    setup.model.refreshBrightnessKeys()

    #expect(setup.brightnessKeys.refreshCount == 1)
    #expect(setup.model.brightnessKeysStatus == .running)
    #expect(setup.model.brightnessKeysMessage == nil)
    #expect(setup.brightnessKeys.startCount == 1)
}

@MainActor
@Test func refreshBrightnessKeysWithoutAGrantKeepsThePermissionLine() {
    let setup = Setup(keysStatus: .needsPermission)
    setup.model.launch()

    setup.model.refreshBrightnessKeys()

    #expect(setup.model.brightnessKeysStatus == .needsPermission)
    #expect(setup.model.brightnessKeysMessage != nil)
}

@MainActor
@Test func aRevokeWhileRunningShowsThePermissionLineAfterTheNextRefresh() {
    let setup = Setup(keysStatus: .running)
    setup.model.launch()
    setup.brightnessKeys.revokesOnRefresh = true

    setup.model.refreshBrightnessKeys()

    #expect(setup.model.brightnessKeysStatus == .needsPermission)
    #expect(setup.model.brightnessKeysMessage?.hasPrefix("Brightness keys need Accessibility permission.") == true)
}

@MainActor
@Test func theLineDisappearsWhenThePermissionFlipsBackToRunning() {
    let setup = Setup(keysStatus: .running)
    setup.model.launch()
    setup.brightnessKeys.revokesOnRefresh = true
    setup.model.refreshBrightnessKeys()
    setup.brightnessKeys.revokesOnRefresh = false
    setup.brightnessKeys.grantsOnRefresh = true

    setup.model.refreshBrightnessKeys()

    #expect(setup.model.brightnessKeysStatus == .running)
    #expect(setup.model.brightnessKeysMessage == nil)
}

@MainActor
@Test func quitWhileNeedingPermissionStopsTheServiceOnceAndMirrorsStopped() {
    let setup = Setup(keysStatus: .needsPermission)
    setup.model.launch()

    setup.model.quit()

    #expect(setup.brightnessKeys.stopCount == 1)
    #expect(setup.model.brightnessKeysStatus == .stopped)
}

@MainActor
@Test func quitWhileFailedStopsTheServiceOnceAndMirrorsStopped() {
    let setup = Setup(keysStatus: .failed)
    setup.model.launch()

    setup.model.quit()

    #expect(setup.brightnessKeys.stopCount == 1)
    #expect(setup.model.brightnessKeysStatus == .stopped)
}

@MainActor
@Test func displayRefreshDoesNotPokeTheBrightnessKeyService() {
    let setup = Setup(keysStatus: .running)
    setup.model.launch()

    setup.model.refresh()
    setup.model.toggle(main.id)
    setup.model.setBrightness(0.5, for: main.id)

    #expect(setup.brightnessKeys.refreshCount == 0)
}

@MainActor
@Test func theBrightnessKeysAreNotRefreshedByLaunch() {
    let setup = Setup(keysStatus: .needsPermission)

    setup.model.launch()

    #expect(setup.brightnessKeys.refreshCount == 0)
}

@MainActor
@Test func quitStopsTheBrightnessKeysBeforeItRestoresTheDisplays() {
    let setup = Setup(connected: [main, dell], keysStatus: .running)
    setup.model.launch()
    setup.model.toggle(dell.id)
    setup.catalog.displays = [main, dell.outOfArrangement]
    setup.log.clear()

    setup.model.quit()

    let stop = setup.log.events.firstIndex(of: "keys.stop")
    let restore = setup.log.events.firstIndex(of: "enable")
    #expect(restore != nil)
    #expect(stop != nil)
    #expect(stop.map { $0 < restore ?? 0 } == true)
    #expect(setup.model.brightnessKeysStatus == .stopped)
}

@MainActor
@Test func quittingTwiceStopsTheBrightnessKeysOnlyOnce() {
    let setup = Setup(keysStatus: .running)
    setup.model.launch()

    setup.model.quit()
    setup.model.quit()

    #expect(setup.brightnessKeys.stopCount == 1)
    #expect(setup.log.events.filter { $0 == "keys.stop" }.count == 1)
}

@MainActor
@Test func launchQuitAndRefreshNeverScheduleAnyWork() {
    let setup = Setup(keysStatus: .needsPermission)

    setup.model.launch()
    setup.model.refreshBrightnessKeys()
    setup.model.quit()

    #expect(setup.scheduler.scheduledCount == 0)
}
