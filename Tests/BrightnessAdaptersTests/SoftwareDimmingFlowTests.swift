import Brightness
import DisplayKernel
import Foundation
import Testing
@testable import BrightnessAdapters

private final class ScriptedGammaDriver: GammaDriver, @unchecked Sendable {
    private let lock = NSLock()
    private var failing: Set<DisplayID> = []

    func fail(_ id: DisplayID) { lock.withLock { _ = failing.insert(id) } }

    func setTransfer(maxIntensity: Float, for id: DisplayID) -> Int32 {
        lock.withLock { failing.contains(id) ? -1001 : 0 }
    }

    func resetTransfer() {}
}

@MainActor
private final class NoHardware: HardwareBrightness {
    func isControllable(_ id: DisplayID) -> Bool { false }
    func level(of id: DisplayID) -> BrightnessLevel? { nil }
    func set(_ level: BrightnessLevel, for id: DisplayID) throws {}
}

@MainActor
private final class StoringMemory: DimmingMemory {
    private var levels: [DisplayID: BrightnessLevel] = [:]

    func level(for id: DisplayID) -> BrightnessLevel? { levels[id] }

    func remember(_ level: BrightnessLevel, for id: DisplayID) { levels[id] = level }
}

@MainActor
@Suite struct SoftwareDimmingFlowTests {
    private let first = DisplayID(1)
    private let second = DisplayID(4)
    private let driver = ScriptedGammaDriver()
    private let memory = StoringMemory()

    private func makeSetBrightness() -> SetBrightness {
        SetBrightness(hardware: NoHardware(), dimmer: GammaSoftwareDimmer(driver: driver), memory: memory)
    }

    @Test func restoringADisplayWhileAnotherOneFailsDoesNotThrowAndRemembersTheRestore() throws {
        let setBrightness = makeSetBrightness()
        try setBrightness(BrightnessLevel(0.5), for: first)
        try setBrightness(BrightnessLevel(0.4), for: second)
        driver.fail(second)

        try setBrightness(.full, for: first)

        #expect(memory.level(for: first) == .full)
    }

    @Test func theFailingDisplayKeepsItsDimLevelInThePersistentMemory() throws {
        let setBrightness = makeSetBrightness()
        try setBrightness(BrightnessLevel(0.5), for: first)
        try setBrightness(BrightnessLevel(0.4), for: second)
        driver.fail(second)

        try setBrightness(.full, for: first)

        #expect(memory.level(for: second) == BrightnessLevel(0.4))
    }
}
