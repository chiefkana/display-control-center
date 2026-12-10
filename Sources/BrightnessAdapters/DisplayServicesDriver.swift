import DisplayKernel

protocol DisplayServicesDriver: Sendable {
    var isAvailable: Bool { get }
    func canChangeBrightness(_ id: DisplayID) -> Bool
    func brightness(of id: DisplayID) -> Float?
    func setBrightness(_ value: Float, for id: DisplayID) -> Int32
}
