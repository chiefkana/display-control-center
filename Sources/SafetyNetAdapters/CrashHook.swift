private struct CrashSlot {
    let installer: SignalInstaller
    let restore: @Sendable () throws -> Void
}

private let crashDeadlineSeconds: UInt32 = 2

nonisolated(unsafe) private var slot: CrashSlot?
nonisolated(unsafe) private var isHandling = false

private func handleCrash(_ signal: Int32) {
    guard let slot else { return }
    slot.installer.armDeadline(seconds: crashDeadlineSeconds)
    let isReentry = isHandling
    isHandling = true
    if !isReentry { try? slot.restore() }
    slot.installer.restoreDefault(for: signal)
    slot.installer.raise(signal)
}

public final class CrashHook: Sendable {
    private let installer: SignalInstaller
    private let signals: CrashSignals
    private let restore: @Sendable () throws -> Void

    public init(
        installer: SignalInstaller,
        signals: CrashSignals = CrashSignals(),
        restore: @escaping @Sendable () throws -> Void
    ) {
        self.installer = installer
        self.signals = signals
        self.restore = restore
    }

    public func install() {
        isHandling = false
        slot = CrashSlot(installer: installer, restore: restore)
        installer.install(handleCrash, for: signals.numbers)
    }

    public func uninstall() {
        signals.numbers.forEach(installer.restoreDefault)
        slot = nil
    }
}
