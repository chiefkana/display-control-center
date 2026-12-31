import CoreGraphics
import Darwin
@testable import DisplayPowerAdapters
import Testing

@MainActor
private final class RecordingSpotlightDriver: SpotlightSystemDriver {
    enum Action: Equatable {
        case clearSavedPosition
        case terminate(pid_t)
    }

    var hostPIDs: [pid_t] = []
    var displayBounds: [CGRect] = []
    var hostWindows: [SpotlightWindow] = []
    private(set) var queriedPIDs: [Set<pid_t>] = []
    private(set) var actions: [Action] = []

    func spotlightHostPIDs() -> [pid_t] { hostPIDs }

    func activeDisplayBounds() -> [CGRect] { displayBounds }

    func windows(for pids: Set<pid_t>) -> [SpotlightWindow] {
        queriedPIDs.append(pids)
        return hostWindows.filter { pids.contains($0.pid) }
    }

    func clearSavedPosition() {
        actions.append(.clearSavedPosition)
    }

    func terminate(_ pid: pid_t) {
        actions.append(.terminate(pid))
    }
}

@MainActor
@Suite struct SpotlightRecoveryControllerTests {
    private let externalDisplay = CGRect(x: 0, y: 0, width: 1920, height: 1080)
    private let secondExternalDisplay = CGRect(x: 1920, y: 0, width: 2560, height: 1440)
    private let driver = RecordingSpotlightDriver()

    private func makeController() -> SpotlightRecoveryController {
        SpotlightRecoveryController(driver: driver)
    }

    @Test func offScreenFloatingSpotlightWindowClearsSavedPositionBeforeTerminatingHost() {
        driver.hostPIDs = [42]
        driver.displayBounds = [externalDisplay]
        driver.hostWindows = [
            SpotlightWindow(pid: 42, layer: 23, bounds: CGRect(x: 588, y: -226, width: 640, height: 189)),
        ]

        makeController().recoverIfOffScreen()

        #expect(driver.actions == [.clearSavedPosition, .terminate(42)])
    }

    @Test func floatingSpotlightWindowInsideAnEnabledDisplayLeavesSpotlightUntouched() {
        driver.hostPIDs = [42]
        driver.displayBounds = [externalDisplay]
        driver.hostWindows = [
            SpotlightWindow(pid: 42, layer: 23, bounds: CGRect(x: 640, y: 168, width: 640, height: 57)),
        ]

        makeController().recoverIfOffScreen()

        #expect(driver.actions.isEmpty)
    }

    @Test func floatingSpotlightWindowIntersectingSecondEnabledDisplayLeavesSpotlightUntouched() {
        driver.hostPIDs = [42]
        driver.displayBounds = [externalDisplay, secondExternalDisplay]
        driver.hostWindows = [
            SpotlightWindow(pid: 42, layer: 23, bounds: CGRect(x: 2240, y: 200, width: 640, height: 189)),
        ]

        makeController().recoverIfOffScreen()

        #expect(driver.actions.isEmpty)
    }

    @Test func backgroundOffScreenSpotlightWindowDoesNotTriggerRecovery() {
        driver.hostPIDs = [42]
        driver.displayBounds = [externalDisplay]
        driver.hostWindows = [
            SpotlightWindow(pid: 42, layer: 0, bounds: CGRect(x: 588, y: -226, width: 640, height: 189)),
        ]

        makeController().recoverIfOffScreen()

        #expect(driver.actions.isEmpty)
    }

    @Test func tinyOffScreenSpotlightWindowsDoNotTriggerRecovery() {
        driver.hostPIDs = [42]
        driver.displayBounds = [externalDisplay]
        driver.hostWindows = [
            SpotlightWindow(pid: 42, layer: 23, bounds: CGRect(x: 588, y: -226, width: 84, height: 77)),
            SpotlightWindow(pid: 42, layer: 23, bounds: CGRect(x: 588, y: -226, width: 100, height: 10)),
        ]

        makeController().recoverIfOffScreen()

        #expect(driver.actions.isEmpty)
    }

    @Test func emptyActiveDisplayBoundsLeavesSpotlightUntouched() {
        driver.hostPIDs = [42]
        driver.displayBounds = []
        driver.hostWindows = [
            SpotlightWindow(pid: 42, layer: 23, bounds: CGRect(x: 588, y: -226, width: 640, height: 189)),
        ]

        makeController().recoverIfOffScreen()

        #expect(driver.actions.isEmpty)
        #expect(driver.queriedPIDs.isEmpty)
    }

    @Test func noRunningSpotlightHostPIDsDoesNothing() {
        driver.hostPIDs = []
        driver.displayBounds = [externalDisplay]
        driver.hostWindows = [
            SpotlightWindow(pid: 42, layer: 23, bounds: CGRect(x: 588, y: -226, width: 640, height: 189)),
        ]

        makeController().recoverIfOffScreen()

        #expect(driver.actions.isEmpty)
        #expect(driver.queriedPIDs.isEmpty)
    }

    @Test func multipleOffScreenFloatingWindowsForOneHostClearAndTerminateOnce() {
        driver.hostPIDs = [42]
        driver.displayBounds = [externalDisplay]
        driver.hostWindows = [
            SpotlightWindow(pid: 42, layer: 23, bounds: CGRect(x: 588, y: -226, width: 640, height: 189)),
            SpotlightWindow(pid: 42, layer: 23, bounds: CGRect(x: 588, y: -400, width: 640, height: 57)),
        ]

        makeController().recoverIfOffScreen()

        #expect(driver.actions == [.clearSavedPosition, .terminate(42)])
    }

    @Test func onlyTheStrandedSpotlightHostPIDIsTerminatedWhenAnotherHostIsOnScreen() {
        driver.hostPIDs = [10, 20]
        driver.displayBounds = [externalDisplay]
        driver.hostWindows = [
            SpotlightWindow(pid: 10, layer: 23, bounds: CGRect(x: 640, y: 168, width: 640, height: 57)),
            SpotlightWindow(pid: 20, layer: 23, bounds: CGRect(x: 588, y: -226, width: 640, height: 189)),
        ]

        makeController().recoverIfOffScreen()

        #expect(driver.actions == [.clearSavedPosition, .terminate(20)])
    }
}
