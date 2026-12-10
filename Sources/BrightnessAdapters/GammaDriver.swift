import DisplayKernel

protocol GammaDriver: Sendable {
    func setTransfer(maxIntensity: Float, for id: DisplayID) -> Int32
    func resetTransfer()
}
