@MainActor
public protocol WatchdogRegistration {
    var isRegistered: Bool { get }
    func register() throws
}
