import Foundation

@objc public protocol HeartbeatReceiving {
    func beat(pid: Int32)
}
