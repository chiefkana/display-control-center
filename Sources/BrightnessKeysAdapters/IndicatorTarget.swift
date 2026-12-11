import CoreGraphics
import DisplayKernel

@MainActor
public protocol DisplayFrameLookup {
    func frame(of id: DisplayID) -> CGRect?
}

public enum IndicatorTarget {
    @MainActor
    public static func frame(for id: DisplayID, size: CGSize, lookup: DisplayFrameLookup) -> CGRect? {
        lookup.frame(of: id).map { IndicatorPlacement.frame(size: size, in: $0) }
    }
}
