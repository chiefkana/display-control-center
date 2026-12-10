import Foundation

@MainActor
public final class ProcessExitWatch {
    private var source: DispatchSourceProcess?
    private var generation = 0

    public init() {}

    isolated deinit {
        source?.cancel()
    }

    public func watch(pid: pid_t, onExit: @escaping @MainActor () -> Void) {
        cancel()
        let watched = generation
        let fire: @MainActor () -> Void = { [weak self] in
            guard let self, self.generation == watched else { return }
            self.cancel()
            onExit()
        }
        if Self.isGone(pid) {
            DispatchQueue.main.async { MainActor.assumeIsolated { fire() } }
            return
        }
        let source = DispatchSource.makeProcessSource(identifier: pid, eventMask: .exit, queue: .main)
        source.setEventHandler { MainActor.assumeIsolated { fire() } }
        self.source = source
        source.resume()
    }

    public func cancel() {
        generation += 1
        source?.cancel()
        source = nil
    }

    private static func isGone(_ pid: pid_t) -> Bool {
        kill(pid, 0) == -1 && errno == ESRCH
    }
}

extension ProcessExitWatch: AppExitWatching {}
