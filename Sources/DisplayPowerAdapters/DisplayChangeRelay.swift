@MainActor
final class DisplayChangeRelay {
    private let handler: @MainActor () -> Void
    private let settleWatch: RegistrySettleWatch
    private var isActive = true

    init(handler: @escaping @MainActor () -> Void, settleWatch: RegistrySettleWatch) {
        self.handler = handler
        self.settleWatch = settleWatch
    }

    nonisolated func notify() {
        Task { @MainActor in
            if isActive { handler() }
        }
    }

    nonisolated func notifyAndSettle() {
        Task { @MainActor in
            guard isActive else { return }
            handler()
            settleWatch.trigger()
        }
    }

    func deactivate() {
        isActive = false
        settleWatch.cancel()
    }
}
