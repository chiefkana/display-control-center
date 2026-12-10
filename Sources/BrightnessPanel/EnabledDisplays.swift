import Brightness
import DisplayKernel
import DisplayPower

@MainActor
public final class EnabledDisplays: DimmedDisplays {
    private let entries: @MainActor () -> [DisplayEntry]

    public init(entries: @escaping @MainActor () -> [DisplayEntry]) {
        self.entries = entries
    }

    public func displayIDs() -> [DisplayID] {
        entries().filter { $0.state == .enabled && $0.display.isInArrangement }.map(\.display.id)
    }
}
