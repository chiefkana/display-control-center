import DisplayKernel

@MainActor
public protocol KnownDisplayIDs {
    func knownIDs() -> [DisplayID]
}
