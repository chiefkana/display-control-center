import DisplayKernel

protocol DDCTransport: Sendable {
    func write(_ payload: [UInt8]) -> Bool
    func read(count: Int) -> [UInt8]?
}

protocol DDCTransportProvider: Sendable {
    func transport(for id: DisplayID) -> DDCTransport?
}
