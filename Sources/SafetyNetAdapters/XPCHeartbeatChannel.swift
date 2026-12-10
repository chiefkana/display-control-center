import Foundation
import SafetyNet

@MainActor
public final class XPCHeartbeatChannel: HeartbeatChannel {
    private let connection: NSXPCConnection

    public init(connection: NSXPCConnection) {
        self.connection = connection
    }

    public convenience init(machServiceName: String) {
        let connection = NSXPCConnection(machServiceName: machServiceName)
        connection.remoteObjectInterface = NSXPCInterface(with: HeartbeatReceiving.self)
        connection.resume()
        self.init(connection: connection)
    }

    isolated deinit {
        connection.invalidate()
    }

    public func invalidate() {
        connection.invalidate()
    }

    public func beat() {
        let proxy = connection.remoteObjectProxyWithErrorHandler { _ in }
        (proxy as? HeartbeatReceiving)?.beat(pid: getpid())
    }
}
