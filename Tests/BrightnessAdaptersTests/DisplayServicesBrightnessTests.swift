import Brightness
import DisplayKernel
import Testing
@testable import BrightnessAdapters

private final class FakeDriver: DisplayServicesDriver, @unchecked Sendable {
    var isAvailable = true
    var canChange = true
    var storedBrightness: Float? = 0.5
    var setStatus: Int32 = 0
    private(set) var writes: [(value: Float, display: DisplayID)] = []

    func canChangeBrightness(_ id: DisplayID) -> Bool { canChange }

    func brightness(of id: DisplayID) -> Float? { storedBrightness }

    func setBrightness(_ value: Float, for id: DisplayID) -> Int32 {
        writes.append((value, id))
        return setStatus
    }
}

@MainActor
@Suite struct DisplayServicesBrightnessTests {
    private let main = DisplayID(1)
    private let dell = DisplayID(4)
    private let driver = FakeDriver()

    private func makeBrightness() -> DisplayServicesBrightness {
        let mainID = main
        return DisplayServicesBrightness(driver: driver, isMainDisplay: { $0 == mainID })
    }

    @Test func mainDisplayIsControllableWhenTheDriverCanChangeBrightness() {
        #expect(makeBrightness().isControllable(main))
    }

    @Test func mainDisplayIsNotControllableWhenTheDriverCannotChangeBrightness() {
        driver.canChange = false

        #expect(!makeBrightness().isControllable(main))
    }

    @Test func externalDisplayIsNeverControllableEvenWhenTheDriverSaysYes() {
        #expect(!makeBrightness().isControllable(dell))
    }

    @Test func missingDisplayServicesSymbolMakesTheMainDisplayNotControllable() {
        driver.isAvailable = false

        #expect(!makeBrightness().isControllable(main))
    }

    @Test func levelIsTheDriverValueAsABrightnessLevel() {
        driver.storedBrightness = 0.75

        #expect(makeBrightness().level(of: main) == BrightnessLevel(0.75))
    }

    @Test func levelAboveOneIsClamped() {
        driver.storedBrightness = 1.5

        #expect(makeBrightness().level(of: main) == BrightnessLevel.full)
    }

    @Test func levelIsNilWhenTheDriverFailsToRead() {
        driver.storedBrightness = nil

        #expect(makeBrightness().level(of: main) == nil)
    }

    @Test func levelIsNilForAnExternalDisplay() {
        #expect(makeBrightness().level(of: dell) == nil)
    }

    @Test func levelIsNilWhenTheMainDisplayIsNotControllable() {
        driver.canChange = false

        #expect(makeBrightness().level(of: main) == nil)
    }

    @Test func setWritesTheExactLevelAsAFloatToTheDriver() throws {
        try makeBrightness().set(BrightnessLevel(0.25), for: main)

        #expect(driver.writes.map(\.value) == [0.25])
        #expect(driver.writes.map(\.display) == [main])
    }

    @Test func setWritesZeroUnchangedWithNoHardwareFloor() throws {
        try makeBrightness().set(BrightnessLevel(0), for: main)

        #expect(driver.writes.map(\.value) == [0])
    }

    @Test func setWritesOneUnchanged() throws {
        try makeBrightness().set(BrightnessLevel(1), for: main)

        #expect(driver.writes.map(\.value) == [1])
    }

    @Test func setReportsTheStatusCodeWhenTheDriverFails() {
        driver.setStatus = -536870212

        #expect(throws: BrightnessError.setFailed(code: -536870212)) {
            try makeBrightness().set(BrightnessLevel(0.5), for: main)
        }
    }

    @Test func setOnAnExternalDisplayThrowsNotControllableAndWritesNothing() {
        #expect(throws: BrightnessError.notControllable) {
            try makeBrightness().set(BrightnessLevel(0.5), for: dell)
        }
        #expect(driver.writes.isEmpty)
    }

    @Test func setWhenTheMainDisplayCannotChangeBrightnessThrowsNotControllableAndWritesNothing() {
        driver.canChange = false

        #expect(throws: BrightnessError.notControllable) {
            try makeBrightness().set(BrightnessLevel(0.5), for: main)
        }
        #expect(driver.writes.isEmpty)
    }

    @Test func setWithAMissingDisplayServicesSymbolThrowsSymbolUnavailableAndWritesNothing() {
        driver.isAvailable = false
        driver.canChange = false

        #expect(throws: BrightnessError.symbolUnavailable) {
            try makeBrightness().set(BrightnessLevel(0.5), for: main)
        }
        #expect(driver.writes.isEmpty)
    }
}
