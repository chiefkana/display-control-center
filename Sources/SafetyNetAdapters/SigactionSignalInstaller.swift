import Foundation

public struct SigactionSignalInstaller: SignalInstaller {
    public init() {}

    public func install(_ handler: SignalHandler, for signals: [Int32]) {
        var action = sigaction()
        action.__sigaction_u.__sa_handler = handler
        sigemptyset(&action.sa_mask)
        signals.forEach { sigaction($0, &action, nil) }
    }

    public func restoreDefault(for signal: Int32) {
        Foundation.signal(signal, SIG_DFL)
    }

    public func armDeadline(seconds: UInt32) {
        alarm(seconds)
    }

    public func raise(_ signal: Int32) {
        var unblocked = sigset_t()
        sigemptyset(&unblocked)
        sigaddset(&unblocked, signal)
        pthread_sigmask(SIG_UNBLOCK, &unblocked, nil)
        Foundation.raise(signal)
    }
}
