import Brightness
import DisplayKernel
import Foundation
import Testing
@testable import BrightnessAdapters

private final class RecordingGammaDriver: GammaDriver, @unchecked Sendable {
    enum Call: Equatable {
        case set(DisplayID, Float)
        case reset
    }

    private let lock = NSLock()
    private var stored: [Call] = []
    private var statuses: [DisplayID: Int32] = [:]

    var calls: [Call] { lock.withLock { stored } }

    func fail(_ id: DisplayID, with status: Int32) { lock.withLock { statuses[id] = status } }
    func recover(_ id: DisplayID) { lock.withLock { statuses[id] = nil } }
    func clear() { lock.withLock { stored.removeAll() } }

    func setTransfer(maxIntensity: Float, for id: DisplayID) -> Int32 {
        lock.withLock {
            stored.append(.set(id, maxIntensity))
            return statuses[id] ?? 0
        }
    }

    func resetTransfer() {
        lock.withLock { stored.append(.reset) }
    }
}

@MainActor
@Suite struct GammaSoftwareDimmerTests {
    private let main = DisplayID(1)
    private let dell = DisplayID(4)
    private let lg = DisplayID(5)
    private let driver = RecordingGammaDriver()

    private func makeDimmer() -> GammaSoftwareDimmer {
        GammaSoftwareDimmer(driver: driver)
    }

    @Test func dimmingADisplaySetsTheTransferForThatDisplayOnly() throws {
        try makeDimmer().apply(BrightnessLevel(0.5), to: dell)

        #expect(driver.calls == [.set(dell, 0.5)])
    }

    @Test func theLevelIsPassedToTheDriverAsAFloatUnchanged() throws {
        try makeDimmer().apply(BrightnessLevel(0.25), to: dell)

        #expect(driver.calls == [.set(dell, 0.25)])
    }

    @Test func aLevelBelowTheDimmingFloorIsPassedThroughWithoutClamping() throws {
        try makeDimmer().apply(BrightnessLevel(0), to: dell)

        #expect(driver.calls == [.set(dell, 0)])
    }

    @Test func fullLevelResetsTheTransferInsteadOfSettingOne() throws {
        let dimmer = makeDimmer()
        try dimmer.apply(BrightnessLevel(0.5), to: dell)
        driver.clear()

        try dimmer.apply(.full, to: dell)

        #expect(driver.calls == [.reset])
    }

    @Test func restoringOneDisplayLeavesTheOtherDimmedAtItsLastLevel() throws {
        let dimmer = makeDimmer()
        try dimmer.apply(BrightnessLevel(0.5), to: main)
        try dimmer.apply(BrightnessLevel(0.4), to: dell)
        driver.clear()

        try dimmer.apply(.full, to: main)

        #expect(driver.calls == [.reset, .set(dell, 0.4)])
    }

    @Test func theOtherDisplayIsReappliedAtItsLatestLevelNotAnEarlierOne() throws {
        let dimmer = makeDimmer()
        try dimmer.apply(BrightnessLevel(0.4), to: dell)
        try dimmer.apply(BrightnessLevel(0.7), to: dell)
        driver.clear()

        try dimmer.apply(.full, to: main)

        #expect(driver.calls == [.reset, .set(dell, 0.7)])
    }

    @Test func aRestoredDisplayIsNotReappliedWhenAnotherDisplayIsRestoredLater() throws {
        let dimmer = makeDimmer()
        try dimmer.apply(BrightnessLevel(0.5), to: main)
        try dimmer.apply(BrightnessLevel(0.4), to: dell)
        try dimmer.apply(.full, to: main)
        driver.clear()

        try dimmer.apply(.full, to: dell)

        #expect(driver.calls == [.reset])
    }

    @Test func restoringADisplayThatWasNeverDimmedStillResetsAndKeepsTheOthersDimmed() throws {
        let dimmer = makeDimmer()
        try dimmer.apply(BrightnessLevel(0.4), to: dell)
        driver.clear()

        try dimmer.apply(.full, to: main)

        #expect(driver.calls == [.reset, .set(dell, 0.4)])
    }

    @Test func aNonZeroDriverStatusThrowsDimmingFailedWithTheCode() {
        driver.fail(dell, with: -1000)

        #expect(throws: BrightnessError.dimmingFailed(code: -1000)) {
            try makeDimmer().apply(BrightnessLevel(0.5), to: dell)
        }
    }

    @Test func aFailedDimIsNotRecordedSoARestoreDoesNotReapplyIt() throws {
        let dimmer = makeDimmer()
        driver.fail(dell, with: -1000)
        try? dimmer.apply(BrightnessLevel(0.3), to: dell)
        driver.clear()

        try dimmer.apply(.full, to: main)

        #expect(driver.calls == [.reset])
    }

    @Test func aFailedDimKeepsThePreviousLevelOfThatDisplayForLaterRestores() throws {
        let dimmer = makeDimmer()
        try dimmer.apply(BrightnessLevel(0.5), to: dell)
        driver.fail(dell, with: -1000)
        try? dimmer.apply(BrightnessLevel(0.3), to: dell)
        driver.recover(dell)
        driver.clear()

        try dimmer.apply(.full, to: main)

        #expect(driver.calls == [.reset, .set(dell, 0.5)])
    }

    @Test func aDisplayDimmedAgainAfterAFailureIsRecordedAtTheNewLevel() throws {
        let dimmer = makeDimmer()
        driver.fail(dell, with: -1000)
        try? dimmer.apply(BrightnessLevel(0.3), to: dell)
        driver.recover(dell)
        try dimmer.apply(BrightnessLevel(0.6), to: dell)
        driver.clear()

        try dimmer.apply(.full, to: main)

        #expect(driver.calls == [.reset, .set(dell, 0.6)])
    }

    private func dimThreeDisplays(_ dimmer: GammaSoftwareDimmer) throws {
        try dimmer.apply(BrightnessLevel(0.5), to: main)
        try dimmer.apply(BrightnessLevel(0.4), to: dell)
        try dimmer.apply(BrightnessLevel(0.3), to: lg)
    }

    @Test func aHealthyDisplayDimmedBeforeARestoreSurvivesItAndIsReappliedByTheNextOne() throws {
        let dimmer = makeDimmer()
        try dimThreeDisplays(dimmer)
        try dimmer.apply(.full, to: main)
        driver.clear()

        try dimmer.apply(.full, to: dell)

        #expect(driver.calls == [.reset, .set(lg, 0.3)])
    }

    @Test func aFailedReapplyOfAnotherDisplayDoesNotMakeTheRestoreThrow() throws {
        let dimmer = makeDimmer()
        try dimThreeDisplays(dimmer)
        driver.fail(dell, with: -1001)

        try dimmer.apply(.full, to: main)
    }

    @Test func aFailedReapplyOfOneDisplayDoesNotStopTheReapplyOfTheNext() throws {
        let dimmer = makeDimmer()
        try dimThreeDisplays(dimmer)
        driver.fail(dell, with: -1001)
        driver.clear()

        try dimmer.apply(.full, to: main)

        #expect(driver.calls == [.reset, .set(dell, 0.4), .set(lg, 0.3)])
    }

    @Test func whenSeveralReappliesFailTheRestoreStillDoesNotThrowAndEveryOneIsAttempted() throws {
        let dimmer = makeDimmer()
        try dimThreeDisplays(dimmer)
        driver.fail(dell, with: -1001)
        driver.fail(lg, with: -1002)
        driver.clear()

        try dimmer.apply(.full, to: main)

        #expect(driver.calls == [.reset, .set(dell, 0.4), .set(lg, 0.3)])
    }

    @Test func theRestoredDisplayIsRecordedAsRestoredEvenWhenAReapplyFails() throws {
        let dimmer = makeDimmer()
        try dimThreeDisplays(dimmer)
        driver.fail(dell, with: -1001)
        try dimmer.apply(.full, to: main)
        driver.recover(dell)
        driver.clear()

        try dimmer.apply(.full, to: lg)

        #expect(!driver.calls.contains(.set(main, 0.5)))
    }

    @Test func aDisplayWhoseReapplyFailedIsEvictedSoALaterResetNeitherRetriesItNorThrowsForIt() throws {
        let dimmer = makeDimmer()
        try dimThreeDisplays(dimmer)
        driver.fail(dell, with: -1001)
        try dimmer.apply(.full, to: main)
        try dimmer.apply(BrightnessLevel(0.5), to: main)
        driver.clear()

        try dimmer.apply(.full, to: lg)

        #expect(driver.calls == [.reset, .set(main, 0.5)])
    }

    @Test func aDisabledDisplayIsEvictedByTheFirstRestoreAndNeverTouchedAgain() throws {
        let dimmer = makeDimmer()
        try dimmer.apply(BrightnessLevel(0.5), to: main)
        try dimmer.apply(BrightnessLevel(0.4), to: dell)
        driver.fail(dell, with: -1001)
        try dimmer.apply(.full, to: main)
        try dimmer.apply(BrightnessLevel(0.5), to: main)
        driver.clear()

        try dimmer.apply(.full, to: main)

        #expect(driver.calls == [.reset])
    }

    @Test func restoringTheDisabledDisplayItselfDoesNotThrowEither() throws {
        let dimmer = makeDimmer()
        try dimmer.apply(BrightnessLevel(0.5), to: main)
        try dimmer.apply(BrightnessLevel(0.4), to: dell)
        driver.fail(dell, with: -1001)
        try dimmer.apply(.full, to: main)

        try dimmer.apply(.full, to: dell)
    }

    @Test func aDisplaysOwnFailedDimStillThrowsItsCode() {
        driver.fail(lg, with: -1002)

        #expect(throws: BrightnessError.dimmingFailed(code: -1002)) {
            try makeDimmer().apply(BrightnessLevel(0.3), to: lg)
        }
    }
}
