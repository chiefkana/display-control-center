@MainActor
public protocol BrightnessKeyService: AnyObject {
    var status: BrightnessKeyStatus { get }

    func start()
    func refresh()
    func stop()
}

public enum BrightnessKeyStatus: Sendable, Hashable {
    case stopped
    case needsPermission
    case running
    case failed
}
