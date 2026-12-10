import DisplayKernel

@MainActor
public protocol DisplayProbing {
    func probe(_ ids: [DisplayID]) async
}
