import DisplayKernel
import DisplayPower
import Testing
@testable import BrightnessPanel

private func display(_ id: UInt32, kind: DisplayKind = .external, inArrangement: Bool = true) -> ConnectedDisplay {
    ConnectedDisplay(
        id: DisplayID(id), name: "Display \(id)", kind: kind, resolution: Resolution(width: 1920, height: 1080),
        isInArrangement: inArrangement)
}

@MainActor
@Test func enabledDisplaysListsTheIDsOfEnabledDisplaysInTheArrangement() {
    let entries = [
        DisplayEntry(display: display(1, kind: .main), state: .enabled),
        DisplayEntry(display: display(2), state: .enabled),
    ]

    #expect(EnabledDisplays(entries: { entries }).displayIDs() == [DisplayID(1), DisplayID(2)])
}

@MainActor
@Test func aDisabledDisplayIsNotListed() {
    let entries = [
        DisplayEntry(display: display(1, kind: .main), state: .enabled),
        DisplayEntry(display: display(2), state: .disabled),
    ]

    #expect(EnabledDisplays(entries: { entries }).displayIDs() == [DisplayID(1)])
}

@MainActor
@Test func anEnabledDisplayOutOfTheArrangementIsNotListed() {
    let entries = [
        DisplayEntry(display: display(1, kind: .main), state: .enabled),
        DisplayEntry(display: display(2, inArrangement: false), state: .enabled),
    ]

    #expect(EnabledDisplays(entries: { entries }).displayIDs() == [DisplayID(1)])
}

@MainActor
@Test func theOrderOfTheEntriesIsKept() {
    let entries = [
        DisplayEntry(display: display(5), state: .enabled),
        DisplayEntry(display: display(3), state: .disabled),
        DisplayEntry(display: display(4), state: .enabled),
        DisplayEntry(display: display(1, kind: .main), state: .enabled),
    ]

    #expect(EnabledDisplays(entries: { entries }).displayIDs() == [DisplayID(5), DisplayID(4), DisplayID(1)])
}

@MainActor
@Test func noEntriesListNoDisplays() {
    #expect(EnabledDisplays(entries: { [] }).displayIDs().isEmpty)
}

@MainActor
private final class EntryBox {
    var entries: [DisplayEntry]

    init(_ entries: [DisplayEntry]) { self.entries = entries }
}

@MainActor
@Test func theEntriesAreReadAgainOnEveryCall() {
    let box = EntryBox([DisplayEntry(display: display(1, kind: .main), state: .enabled)])
    let enabled = EnabledDisplays(entries: { box.entries })
    #expect(enabled.displayIDs() == [DisplayID(1)])

    box.entries.append(DisplayEntry(display: display(2), state: .enabled))

    #expect(enabled.displayIDs() == [DisplayID(1), DisplayID(2)])
}
