import BrightnessKeys
import Testing
@testable import BrightnessKeysAdapters

@MainActor
private final class PressRecorder {
    var presses: [KeyPress] = []
    var outcome: KeyOutcome = .handled

    func handle(_ press: KeyPress) -> KeyOutcome {
        presses.append(press)
        return outcome
    }
}

@MainActor
private final class Harness {
    let permission: FakePermission
    let installer = FakeTapInstaller()
    let recorder = PressRecorder()
    let controller: BrightnessKeyTapController

    init(trusted: Bool) {
        permission = FakePermission(trusted: trusted)
        controller = BrightnessKeyTapController(permission: permission, installer: installer, handle: recorder.handle)
    }
}

@MainActor
@Test func startWithoutPermissionPromptsOnceAndDoesNotInstallTheTap() {
    let harness = Harness(trusted: false)

    harness.controller.start()

    #expect(harness.permission.promptCount == 1)
    #expect(harness.installer.installCount == 0)
    #expect(harness.controller.state == .needsPermission)
}

@MainActor
@Test func startWithPermissionInstallsTheTap() {
    let harness = Harness(trusted: true)

    harness.controller.start()

    #expect(harness.permission.promptCount == 0)
    #expect(harness.installer.installCount == 1)
    #expect(harness.controller.state == .running)
}

@MainActor
@Test func startWhenTheTapCannotBeInstalledReportsFailed() {
    let harness = Harness(trusted: true)
    harness.installer.installResult = false

    harness.controller.start()

    #expect(harness.controller.state == .failed)
}

@MainActor
@Test func startTwiceInstallsTheTapOnce() {
    let harness = Harness(trusted: true)

    harness.controller.start()
    harness.controller.start()

    #expect(harness.installer.installCount == 1)
}

@MainActor
@Test func refreshAfterPermissionIsGrantedInstallsTheTapWithoutPrompting() {
    let harness = Harness(trusted: false)
    harness.controller.start()

    harness.permission.isTrusted = true
    harness.controller.refresh()

    #expect(harness.installer.installCount == 1)
    #expect(harness.permission.promptCount == 1)
    #expect(harness.controller.state == .running)
}

@MainActor
@Test func refreshWhileStillUntrustedInstallsNothingAndDoesNotPromptAgain() {
    let harness = Harness(trusted: false)
    harness.controller.start()

    harness.controller.refresh()

    #expect(harness.installer.installCount == 0)
    #expect(harness.permission.promptCount == 1)
    #expect(harness.controller.state == .needsPermission)
}

@MainActor
@Test func refreshWhileRunningDoesNotInstallAgain() {
    let harness = Harness(trusted: true)
    harness.controller.start()

    harness.controller.refresh()

    #expect(harness.installer.installCount == 1)
}

@MainActor
@Test func aRevokedPermissionWhileRunningRemovesTheTapAndReportsNeedsPermissionWithoutPrompting() {
    let harness = Harness(trusted: true)
    harness.controller.start()

    harness.permission.isTrusted = false
    harness.controller.refresh()

    #expect(harness.installer.removeCount == 1)
    #expect(harness.permission.promptCount == 0)
    #expect(harness.controller.state == .needsPermission)
}

@MainActor
@Test func regrantingPermissionAfterARevokeInstallsTheTapAgainWithoutPrompting() {
    let harness = Harness(trusted: true)
    harness.controller.start()
    harness.permission.isTrusted = false
    harness.controller.refresh()

    harness.permission.isTrusted = true
    harness.controller.refresh()

    #expect(harness.installer.installCount == 2)
    #expect(harness.installer.removeCount == 1)
    #expect(harness.permission.promptCount == 0)
    #expect(harness.controller.state == .running)
}

@MainActor
@Test func aRunningTapWithPermissionStillTrustedIsLeftAloneByRefresh() {
    let harness = Harness(trusted: true)
    harness.controller.start()

    harness.controller.refresh()
    harness.controller.refresh()

    #expect(harness.installer.installCount == 1)
    #expect(harness.installer.removeCount == 0)
    #expect(harness.controller.state == .running)
}

@MainActor
@Test func stopRemovesTheTapAndReturnsToStopped() {
    let harness = Harness(trusted: true)
    harness.controller.start()

    harness.controller.stop()

    #expect(harness.installer.removeCount == 1)
    #expect(harness.controller.state == .stopped)
}

@MainActor
@Test func brightnessKeyDownIsHandledWithItsKeyPressAndConsumed() throws {
    let harness = Harness(trusted: true)
    harness.controller.start()

    let disposition = try #require(harness.installer.deliver(mediaEvent(brightnessUp)))

    #expect(harness.recorder.presses == [KeyPress(key: .up, isFineStep: false)])
    #expect(disposition == .consume)
}

@MainActor
@Test func optionShiftBrightnessKeyDownIsHandledAsFineStep() throws {
    let harness = Harness(trusted: true)
    harness.controller.start()

    _ = try #require(harness.installer.deliver(mediaEvent(brightnessDown), modifiers: ModifierFlags(option: true, shift: true)))

    #expect(harness.recorder.presses == [KeyPress(key: .down, isFineStep: true)])
}

@MainActor
@Test func autoRepeatKeyDownIsHandledAgainAndConsumedWithItsKeyUp() throws {
    let harness = Harness(trusted: true)
    harness.controller.start()

    let first = try #require(harness.installer.deliver(mediaEvent(brightnessUp)))
    let repeated = try #require(harness.installer.deliver(mediaEvent(brightnessUp, repeating: true)))
    let up = try #require(harness.installer.deliver(mediaEvent(brightnessUp, down: false)))

    #expect(harness.recorder.presses == [KeyPress(key: .up, isFineStep: false), KeyPress(key: .up, isFineStep: false)])
    #expect(first == .consume)
    #expect(repeated == .consume)
    #expect(up == .consume)
}

@MainActor
@Test func keyDownPassedThroughByTheHandlerIsPassedThrough() throws {
    let harness = Harness(trusted: true)
    harness.recorder.outcome = .passedThrough
    harness.controller.start()

    let disposition = try #require(harness.installer.deliver(mediaEvent(brightnessUp)))

    #expect(disposition == .passThrough)
}

@MainActor
@Test func keyUpOfAConsumedKeyDownIsConsumedAndNotHandledAgain() throws {
    let harness = Harness(trusted: true)
    harness.controller.start()
    _ = try #require(harness.installer.deliver(mediaEvent(brightnessUp)))

    let disposition = try #require(harness.installer.deliver(mediaEvent(brightnessUp, down: false)))

    #expect(disposition == .consume)
    #expect(harness.recorder.presses.count == 1)
}

@MainActor
@Test func keyUpOfAPassedThroughKeyDownIsPassedThrough() throws {
    let harness = Harness(trusted: true)
    harness.recorder.outcome = .passedThrough
    harness.controller.start()
    _ = try #require(harness.installer.deliver(mediaEvent(brightnessDown)))

    let disposition = try #require(harness.installer.deliver(mediaEvent(brightnessDown, down: false)))

    #expect(disposition == .passThrough)
}

@MainActor
@Test func volumeKeyIsPassedThroughWithoutHandlingWhileBrightnessKeyIsConsumed() throws {
    let harness = Harness(trusted: true)
    harness.controller.start()

    let brightness = try #require(harness.installer.deliver(mediaEvent(brightnessUp)))
    let volume = try #require(harness.installer.deliver(mediaEvent(volumeUp)))

    #expect(brightness == .consume)
    #expect(volume == .passThrough)
    #expect(harness.recorder.presses == [KeyPress(key: .up, isFineStep: false)])
}

@MainActor
@Test func stopForgetsConsumedKeyDownSoItsKeyUpAfterRestartIsPassedThrough() throws {
    let harness = Harness(trusted: true)
    harness.controller.start()
    _ = try #require(harness.installer.deliver(mediaEvent(brightnessUp)))
    harness.controller.stop()

    harness.controller.start()
    let up = try #require(harness.installer.deliver(mediaEvent(brightnessUp, down: false)))

    #expect(up == .passThrough)
}

@MainActor
@Test func deliveryAfterTheControllerIsReleasedPassesThrough() throws {
    let installer = FakeTapInstaller()
    let recorder = PressRecorder()
    var controller: BrightnessKeyTapController? = BrightnessKeyTapController(
        permission: FakePermission(trusted: true),
        installer: installer,
        handle: recorder.handle
    )
    controller?.start()
    controller = nil

    let disposition = try #require(installer.deliver(mediaEvent(brightnessUp)))

    #expect(disposition == .passThrough)
    #expect(recorder.presses.isEmpty)
}

@MainActor
@Test func fineKeyDownIsConsumedAndItsKeyUpWithoutModifiersIsConsumedWithoutHandling() throws {
    let harness = Harness(trusted: true)
    harness.controller.start()
    let optionShift = ModifierFlags(option: true, shift: true)

    let down = try #require(harness.installer.deliver(mediaEvent(brightnessDown), modifiers: optionShift))
    let up = try #require(harness.installer.deliver(mediaEvent(brightnessDown, down: false), modifiers: ModifierFlags()))

    #expect(down == .consume)
    #expect(up == .consume)
    #expect(harness.recorder.presses == [KeyPress(key: .down, isFineStep: true)])
}

@MainActor
@Test func keyUpIsConsumedWhateverModifiersAreHeldAtKeyUp() throws {
    let harness = Harness(trusted: true)
    harness.controller.start()
    _ = try #require(harness.installer.deliver(mediaEvent(brightnessUp), modifiers: ModifierFlags(option: true)))

    let up = try #require(harness.installer.deliver(mediaEvent(brightnessUp, down: false), modifiers: ModifierFlags(option: true, shift: true)))

    #expect(up == .consume)
    #expect(harness.recorder.presses == [KeyPress(key: .up, isFineStep: false)])
}
