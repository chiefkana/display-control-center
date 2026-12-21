import BrightnessKeys
import DisplayKernel
import DisplayPower

@MainActor
public final class ListDisplayStates: DisplayStates {
    private let entries: @MainActor () -> [DisplayEntry]

    public init(entries: @escaping @MainActor () -> [DisplayEntry]) {
        self.entries = entries
    }

    public func state(of id: DisplayID) -> DisplayState? {
        entries().first { $0.display.id == id }.map { entry in
            entry.display.isInArrangement && entry.state == .enabled ? .enabled : .disabled
        }
    }
}
