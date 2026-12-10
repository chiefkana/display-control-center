import Foundation

@MainActor
public protocol AppExitWatching {
    func watch(pid: pid_t, onExit: @escaping @MainActor () -> Void)
}
