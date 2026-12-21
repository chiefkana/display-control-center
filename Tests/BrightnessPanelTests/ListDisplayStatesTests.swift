import BrightnessKeys
import DisplayKernel
import DisplayPower
import Testing
@testable import BrightnessPanel

private let listMain = DisplayID(1)
private let listDell = DisplayID(2)
private let listLG = DisplayID(3)

private func connected(_ id: DisplayID, inArrangement: Bool) -> ConnectedDisplay {
    ConnectedDisplay(
        id: id, name: "Display \(id.rawValue)", kind: id == listMain ? .main : .external,
        resolution: Resolution(width: 1920, height: 1080), isInArrangement: inArrangement)
}

@MainActor
final class MutableEntries {
    var entries: [DisplayEntry]

    init(_ entries: [DisplayEntry]) {
        self.entries = entries
    }
}

@MainActor
@Test func enabledDisplayInTheArrangementIsEnabled() {
    let source = MutableEntries([DisplayEntry(display: connected(listMain, inArrangement: true), state: .enabled)])
    let states = ListDisplayStates(entries: { source.entries })

    #expect(states.state(of: listMain) == .enabled)
}

@MainActor
@Test func disabledEntryIsDisabledEvenWhenItIsInTheArrangement() {
    let source = MutableEntries([DisplayEntry(display: connected(listDell, inArrangement: true), state: .disabled)])
    let states = ListDisplayStates(entries: { source.entries })

    #expect(states.state(of: listDell) == .disabled)
}

@MainActor
@Test func enabledEntryOutOfTheArrangementIsDisabled() {
    let source = MutableEntries([DisplayEntry(display: connected(listDell, inArrangement: false), state: .enabled)])
    let states = ListDisplayStates(entries: { source.entries })

    #expect(states.state(of: listDell) == .disabled)
}

@MainActor
@Test func unknownDisplayIDHasNoState() {
    let source = MutableEntries([DisplayEntry(display: connected(listMain, inArrangement: true), state: .enabled)])
    let states = ListDisplayStates(entries: { source.entries })

    #expect(states.state(of: listLG) == nil)
}

@MainActor
@Test func stateIsReadFromTheEntriesOnEveryCall() {
    let source = MutableEntries([DisplayEntry(display: connected(listDell, inArrangement: true), state: .enabled)])
    let states = ListDisplayStates(entries: { source.entries })
    #expect(states.state(of: listDell) == .enabled)

    source.entries = [DisplayEntry(display: connected(listDell, inArrangement: true), state: .disabled)]

    #expect(states.state(of: listDell) == .disabled)
}
