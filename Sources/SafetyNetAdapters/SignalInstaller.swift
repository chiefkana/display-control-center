public typealias SignalHandler = @convention(c) (Int32) -> Void

public protocol SignalInstaller: Sendable {
    func install(_ handler: SignalHandler, for signals: [Int32])
    func restoreDefault(for signal: Int32)
    func raise(_ signal: Int32)
    func armDeadline(seconds: UInt32)
}
