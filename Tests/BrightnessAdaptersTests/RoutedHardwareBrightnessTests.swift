import Brightness
import DisplayKernel
import Testing
@testable import BrightnessAdapters

@MainActor
private final class RecordingHardware: HardwareBrightness {
    enum Call: Equatable {
        case isControllable(DisplayID)
        case level(DisplayID)
        case set(BrightnessLevel, DisplayID)
    }

    var claimed: Set<DisplayID>
    var levels: [DisplayID: BrightnessLevel] = [:]
    var error: BrightnessError?
    private(set) var calls: [Call] = []

    init(claimed: Set<DisplayID> = []) {
        self.claimed = claimed
    }

    func isControllable(_ id: DisplayID) -> Bool {
        calls.append(.isControllable(id))
        return claimed.contains(id)
    }

    func level(of id: DisplayID) -> BrightnessLevel? {
        calls.append(.level(id))
        return levels[id]
    }

    func set(_ level: BrightnessLevel, for id: DisplayID) throws {
        calls.append(.set(level, id))
        if let error { throw error }
    }
}

@MainActor
private final class RecordingDimmer: SoftwareDimmer {
    private(set) var applied: [(level: BrightnessLevel, display: DisplayID)] = []

    func apply(_ level: BrightnessLevel, to id: DisplayID) throws {
        applied.append((level, id))
    }
}

@MainActor
private final class StoringMemory: DimmingMemory {
    private var levels: [DisplayID: BrightnessLevel] = [:]

    func level(for id: DisplayID) -> BrightnessLevel? { levels[id] }

    func remember(_ level: BrightnessLevel, for id: DisplayID) { levels[id] = level }
}

@MainActor
@Suite struct RoutedHardwareBrightnessTests {
    private let main = DisplayID(1)
    private let dell = DisplayID(4)
    private let unknown = DisplayID(7)
    private let mainAdapter = RecordingHardware(claimed: [DisplayID(1)])
    private let externalAdapter = RecordingHardware(claimed: [DisplayID(4)])

    private func makeRouted() -> RoutedHardwareBrightness {
        RoutedHardwareBrightness(main: mainAdapter, external: externalAdapter)
    }

    @Test func aDisplayClaimedByTheMainAdapterIsControllable() {
        #expect(makeRouted().isControllable(main))
    }

    @Test func aDisplayClaimedByTheExternalAdapterIsControllable() {
        #expect(makeRouted().isControllable(dell))
    }

    @Test func aDisplayNeitherAdapterClaimsIsNotControllable() {
        #expect(!makeRouted().isControllable(unknown))
    }

    @Test func theExternalAdapterIsNotAskedWhetherItControlsADisplayTheMainAdapterClaims() {
        _ = makeRouted().isControllable(main)

        #expect(externalAdapter.calls.isEmpty)
    }

    @Test func theMainAdapterIsAskedFirstAndTheExternalAdapterNextForAnUnclaimedDisplay() {
        _ = makeRouted().isControllable(dell)

        #expect(mainAdapter.calls == [.isControllable(dell)])
        #expect(externalAdapter.calls == [.isControllable(dell)])
    }

    @Test func levelComesFromTheMainAdapterForADisplayItClaims() {
        mainAdapter.levels[main] = BrightnessLevel(0.6)

        #expect(makeRouted().level(of: main) == BrightnessLevel(0.6))
    }

    @Test func levelComesFromTheExternalAdapterForADisplayTheMainAdapterDoesNotClaim() {
        externalAdapter.levels[dell] = BrightnessLevel(0.3)

        #expect(makeRouted().level(of: dell) == BrightnessLevel(0.3))
    }

    @Test func levelIsNilForADisplayNeitherAdapterClaims() {
        #expect(makeRouted().level(of: unknown) == nil)
    }

    @Test func theExternalAdapterIsNeverAskedForTheLevelOfADisplayTheMainAdapterClaims() {
        mainAdapter.levels[main] = nil

        #expect(makeRouted().level(of: main) == nil)
        #expect(externalAdapter.calls.isEmpty)
    }

    @Test func setGoesToTheMainAdapterForADisplayItClaims() throws {
        try makeRouted().set(BrightnessLevel(0.5), for: main)

        #expect(mainAdapter.calls.contains(.set(BrightnessLevel(0.5), main)))
        #expect(externalAdapter.calls.isEmpty)
    }

    @Test func setGoesToTheExternalAdapterForADisplayTheMainAdapterDoesNotClaim() throws {
        try makeRouted().set(BrightnessLevel(0.5), for: dell)

        #expect(externalAdapter.calls.contains(.set(BrightnessLevel(0.5), dell)))
        #expect(!mainAdapter.calls.contains(.set(BrightnessLevel(0.5), dell)))
    }

    @Test func setOnADisplayNeitherAdapterClaimsThrowsNotControllableAndWritesNothing() {
        #expect(throws: BrightnessError.notControllable) {
            try makeRouted().set(BrightnessLevel(0.5), for: unknown)
        }
        #expect(!mainAdapter.calls.contains(.set(BrightnessLevel(0.5), unknown)))
        #expect(!externalAdapter.calls.contains(.set(BrightnessLevel(0.5), unknown)))
    }

    @Test func anErrorFromTheMainAdapterPropagatesUnchanged() {
        mainAdapter.error = .setFailed(code: 5)

        #expect(throws: BrightnessError.setFailed(code: 5)) {
            try makeRouted().set(BrightnessLevel(0.5), for: main)
        }
    }

    @Test func anErrorFromTheExternalAdapterPropagatesUnchanged() {
        externalAdapter.error = .ddcWriteFailed

        #expect(throws: BrightnessError.ddcWriteFailed) {
            try makeRouted().set(BrightnessLevel(0.5), for: dell)
        }
    }

    @Test func routingIsByClaimOnlySoAnExternalDisplayWithoutDDCGetsSoftwareDimming() throws {
        let dimmer = RecordingDimmer()
        let setBrightness = SetBrightness(hardware: makeRouted(), dimmer: dimmer, memory: StoringMemory())

        let reading = try setBrightness(BrightnessLevel(0.5), for: unknown)

        #expect(reading.mode == .softwareDimming)
        #expect(dimmer.applied.map(\.display) == [unknown])
    }

    @Test func aDisplayAnAdapterClaimsGetsHardwareBrightnessAndNoSoftwareDimming() throws {
        let dimmer = RecordingDimmer()
        let setBrightness = SetBrightness(hardware: makeRouted(), dimmer: dimmer, memory: StoringMemory())

        let reading = try setBrightness(BrightnessLevel(0.5), for: dell)

        #expect(reading.mode == .hardware)
        #expect(dimmer.applied.isEmpty)
    }
}
