import Foundation

public final class HeartbeatListener: NSObject, NSXPCListenerDelegate {
    private let codeSigningRequirement: String?
    private let onBeat: @MainActor (pid_t) -> Void

    public init(codeSigningRequirement: String?, onBeat: @escaping @MainActor (pid_t) -> Void) {
        self.codeSigningRequirement = codeSigningRequirement
        self.onBeat = onBeat
    }

    public func listener(_ listener: NSXPCListener, shouldAcceptNewConnection newConnection: NSXPCConnection) -> Bool {
        if let codeSigningRequirement { newConnection.setCodeSigningRequirement(codeSigningRequirement) }
        newConnection.exportedInterface = NSXPCInterface(with: HeartbeatReceiving.self)
        newConnection.exportedObject = ConnectionHeartbeatReceiver(pid: newConnection.processIdentifier, onBeat: onBeat)
        newConnection.resume()
        return true
    }
}

private final class ConnectionHeartbeatReceiver: NSObject, HeartbeatReceiving {
    private let pid: pid_t
    private let onBeat: @MainActor (pid_t) -> Void

    init(pid: pid_t, onBeat: @escaping @MainActor (pid_t) -> Void) {
        self.pid = pid
        self.onBeat = onBeat
    }

    func beat(pid claimed: Int32) {
        guard claimed == pid else { return }
        let onBeat = onBeat
        let pid = pid
        DispatchQueue.main.async {
            MainActor.assumeIsolated { onBeat(pid) }
        }
    }
}
