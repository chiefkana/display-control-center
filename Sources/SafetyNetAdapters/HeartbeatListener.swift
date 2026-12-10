import Foundation

public final class HeartbeatListener: NSObject, NSXPCListenerDelegate, HeartbeatReceiving {
    private let onBeat: @MainActor (pid_t) -> Void

    public init(onBeat: @escaping @MainActor (pid_t) -> Void) {
        self.onBeat = onBeat
    }

    public func listener(_ listener: NSXPCListener, shouldAcceptNewConnection newConnection: NSXPCConnection) -> Bool {
        newConnection.exportedInterface = NSXPCInterface(with: HeartbeatReceiving.self)
        newConnection.exportedObject = self
        newConnection.resume()
        return true
    }

    public func beat(pid: Int32) {
        let onBeat = onBeat
        DispatchQueue.main.async {
            MainActor.assumeIsolated { onBeat(pid) }
        }
    }
}
