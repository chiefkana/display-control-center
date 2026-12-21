import BrightnessKeys

public typealias TapHandler = @MainActor (MediaKeyEvent, ModifierFlags) -> TapDisposition

@MainActor
public protocol AccessibilityPermission {
    var isTrusted: Bool { get }
    func requestPrompt()
}

@MainActor
public protocol TapInstaller {
    func install(handler: @escaping TapHandler) -> Bool
    func remove()
}

public enum KeyTapState: Sendable, Hashable {
    case stopped
    case needsPermission
    case running
    case failed
}

@MainActor
public final class BrightnessKeyTapController {
    public private(set) var state: KeyTapState = .stopped

    private let permission: AccessibilityPermission
    private let installer: TapInstaller
    private let handle: (KeyPress) -> KeyOutcome
    private var tracker = ConsumedKeyTracker()

    public init(
        permission: AccessibilityPermission,
        installer: TapInstaller,
        handle: @escaping (KeyPress) -> KeyOutcome
    ) {
        self.permission = permission
        self.installer = installer
        self.handle = handle
    }

    public func start() {
        guard state == .stopped else { return }
        guard permission.isTrusted else {
            permission.requestPrompt()
            state = .needsPermission
            return
        }
        install()
    }

    public func refresh() {
        switch (state, permission.isTrusted) {
        case (.running, false):
            tearDown()
            state = .needsPermission
        case (.needsPermission, true), (.failed, true):
            install()
        default:
            return
        }
    }

    public func stop() {
        tearDown()
        state = .stopped
    }

    private func tearDown() {
        installer.remove()
        tracker = ConsumedKeyTracker()
    }

    private func install() {
        let installed = installer.install { [weak self] event, modifiers in
            self?.dispose(event, modifiers: modifiers) ?? .passThrough
        }
        state = installed ? .running : .failed
    }

    private func dispose(_ event: MediaKeyEvent, modifiers: ModifierFlags) -> TapDisposition {
        guard let key = event.brightnessKey else { return .passThrough }
        guard event.isKeyDown else {
            return tracker.keyUp(of: key) ? .consume : .passThrough
        }
        let outcome = KeyPressDecoder.press(from: event, modifiers: modifiers).map(handle)
        tracker.keyDown(consumed: outcome == .handled, key: key)
        return EventTapDecision.disposition(for: outcome)
    }
}
