import Brightness
import DisplayKernel
import DisplayPower
@testable import BrightnessKeys

let mainDisplay = DisplayID(1)
let dell = DisplayID(2)
let lg = DisplayID(3)

struct PortFailure: Error, Equatable {}

struct Command: Equatable {
    let level: BrightnessLevel
    let id: DisplayID
}

struct Shown: Equatable {
    let level: BrightnessLevel
    let id: DisplayID
    let mode: BrightnessMode
}

final class FakeHardware: HardwareBrightness {
    var controllable: Set<DisplayID>
    var levels: [DisplayID: BrightnessLevel]
    var failure: PortFailure?
    var readableAfterSet = true
    private(set) var commands: [Command] = []

    init(controllable: Set<DisplayID> = [], levels: [DisplayID: BrightnessLevel] = [:]) {
        self.controllable = controllable
        self.levels = levels
    }

    func isControllable(_ id: DisplayID) -> Bool { controllable.contains(id) }

    func level(of id: DisplayID) -> BrightnessLevel? { levels[id] }

    func set(_ level: BrightnessLevel, for id: DisplayID) throws {
        if let failure { throw failure }
        levels[id] = readableAfterSet ? level : nil
        commands.append(Command(level: level, id: id))
    }
}

final class FakeDimmer: SoftwareDimmer {
    private(set) var commands: [Command] = []

    func apply(_ level: BrightnessLevel, to id: DisplayID) throws {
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

@MainActor
final class FakeCursorDisplays: CursorDisplays {
    var display: DisplayID?

    func displayUnderCursor() -> DisplayID? { display }
}

@MainActor
final class FakeDisplayStates: DisplayStates {
    var states: [DisplayID: DisplayState]

    init(_ states: [DisplayID: DisplayState] = [:]) {
        self.states = states
    }

    func state(of id: DisplayID) -> DisplayState? { states[id] }
}

@MainActor
final class FakeBrightnessIndicator: BrightnessIndicator {
    private(set) var shown: [Shown] = []

    func show(_ level: BrightnessLevel, on id: DisplayID, mode: BrightnessMode) {
        shown.append(Shown(level: level, id: id, mode: mode))
    }
}
