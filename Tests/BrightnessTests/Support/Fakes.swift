import DisplayKernel
@testable import Brightness

let mainDisplay = DisplayID(1)
let dell = DisplayID(2)
let lg = DisplayID(3)

struct PortFailure: Error, Equatable {}

struct Command: Equatable {
    let level: BrightnessLevel
    let id: DisplayID
}

final class FakeHardware: HardwareBrightness {
    var controllable: Set<DisplayID>
    var levels: [DisplayID: BrightnessLevel]
    var failure: PortFailure?
    var failures: [DisplayID: Error] = [:]
    private(set) var commands: [Command] = []

    init(controllable: Set<DisplayID> = [], levels: [DisplayID: BrightnessLevel] = [:]) {
        self.controllable = controllable
        self.levels = levels
    }

    func isControllable(_ id: DisplayID) -> Bool { controllable.contains(id) }

    func level(of id: DisplayID) -> BrightnessLevel? { levels[id] }

    func set(_ level: BrightnessLevel, for id: DisplayID) throws {
        if let failure { throw failure }
        if let failure = failures[id] { throw failure }
        levels[id] = level
        commands.append(Command(level: level, id: id))
    }
}

final class FakeBrightnessClaims: BrightnessClaims {
    private var claims: [DisplayID: BrightnessClaim]
    private var ids: [DisplayID]
    private(set) var remembered: [BrightnessClaim] = []

    init(_ claims: [DisplayID: BrightnessClaim] = [:], order: [DisplayID]? = nil) {
        self.claims = claims
        ids = order ?? claims.keys.sorted { $0.rawValue < $1.rawValue }
    }

    func claim(for id: DisplayID) -> BrightnessClaim? { claims[id] }

    func remember(_ claim: BrightnessClaim, for id: DisplayID) {
        if claims[id] == nil { ids.append(id) }
        claims[id] = claim
        remembered.append(claim)
    }

    func claimedDisplayIDs() -> [DisplayID] { ids }
}

final class FakeDimmer: SoftwareDimmer {
    var failure: PortFailure?
    var failures: [DisplayID: Error] = [:]
    private(set) var commands: [Command] = []

    func apply(_ level: BrightnessLevel, to id: DisplayID) throws {
        if let failure { throw failure }
        if let failure = failures[id] { throw failure }
        commands.append(Command(level: level, id: id))
    }
}

final class FakeDimmingMemory: DimmingMemory {
    private var levels: [DisplayID: BrightnessLevel]
    private(set) var remembered: [Command] = []

    init(_ levels: [DisplayID: BrightnessLevel] = [:]) {
        self.levels = levels
    }

    func level(for id: DisplayID) -> BrightnessLevel? { levels[id] }

    func remember(_ level: BrightnessLevel, for id: DisplayID) {
        levels[id] = level
        remembered.append(Command(level: level, id: id))
    }
}

struct DisplayFailure: Error, Equatable {
    let id: DisplayID
}

final class FakeDimmedDisplays: DimmedDisplays {
    var ids: [DisplayID]

    init(_ ids: [DisplayID] = []) {
        self.ids = ids
    }

    func displayIDs() -> [DisplayID] { ids }
}
