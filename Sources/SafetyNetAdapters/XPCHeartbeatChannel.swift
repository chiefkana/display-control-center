import Foundation
import SafetyNet

@MainActor
public final class XPCHeartbeatChannel: HeartbeatChannel {
    private let makeConnection: (() -> NSXPCConnection)?
    private var connection: NSXPCConnection?
    private var isInvalidated = false

    private init(connection: NSXPCConnection?, makeConnection: (() -> NSXPCConnection)?) {
        self.makeConnection = makeConnection
        if let connection { adopt(connection) }
    }

    public convenience init(connection: NSXPCConnection) {
        self.init(connection: connection, makeConnection: nil)
    }

    public convenience init(makeConnection: @escaping () -> NSXPCConnection) {
        self.init(connection: nil, makeConnection: makeConnection)
    }

    public convenience init(machServiceName: String) {
        self.init {
            let connection = NSXPCConnection(machServiceName: machServiceName)
            connection.remoteObjectInterface = NSXPCInterface(with: HeartbeatReceiving.self)
            connection.resume()
            return connection
        }
    }

    isolated deinit {
        connection?.invalidate()
    }

    public func invalidate() {
        isInvalidated = true
        connection?.invalidate()
        connection = nil
    }

    public func beat() {
        guard !isInvalidated else { return }
        if connection == nil, let fresh = makeConnection?() { adopt(fresh) }
        let proxy = connection?.remoteObjectProxyWithErrorHandler { _ in }
        (proxy as? HeartbeatReceiving)?.beat(pid: getpid())
    }

    private func adopt(_ adopted: NSXPCConnection) {
        connection = adopted
        adopted.invalidationHandler = { [weak self, weak adopted] in
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.drop(adopted) }
            }
        }
    }

    private func drop(_ dropped: NSXPCConnection?) {
        guard connection === dropped else { return }
        connection = nil
    }
}
