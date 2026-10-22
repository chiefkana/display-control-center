import DisplayKernel

public protocol DisabledDisplayMemory {
    func disabledIDs() -> [DisplayID]
    func remember(_ id: DisplayID)
    func forget(_ id: DisplayID)
}
