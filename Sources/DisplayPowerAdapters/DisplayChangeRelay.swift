@MainActor
final class DisplayChangeRelay {
    private let handler: @MainActor () -> Void
    private var isActive = true

    init(handler: @escaping @MainActor () -> Void) {
        self.handler = handler
    }

    nonisolated func notify() {
        Task { @MainActor in
            if isActive { handler() }
        }
    }

    func deactivate() {
        isActive = false
    }
}
