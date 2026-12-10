import Foundation
@testable import SafetyNetAdapters
import Testing

nonisolated(unsafe) private var handledCount = 0

private func countHandled(_ signal: Int32) {
    handledCount += 1
}

private func isDefaultDisposition(_ signal: Int32) -> Bool {
    var current = sigaction()
    sigaction(signal, nil, &current)
    return unsafeBitCast(current.__sigaction_u.__sa_handler, to: Int.self) == 0
}

private func block(_ signal: Int32) {
    var blocked = sigset_t()
    sigemptyset(&blocked)
    sigaddset(&blocked, signal)
    pthread_sigmask(SIG_BLOCK, &blocked, nil)
}

private func isBlocked(_ signal: Int32) -> Bool {
    var current = sigset_t()
    pthread_sigmask(SIG_BLOCK, nil, &current)
    return sigismember(&current, signal) == 1
}

private func waitForHandler(timeout: TimeInterval = 2) {
    let deadline = Date().addingTimeInterval(timeout)
    while handledCount == 0 && Date() < deadline { usleep(1_000) }
}

@Suite(.serialized)
struct SigactionSignalInstallerTests {
    private let installer = SigactionSignalInstaller()

    init() { handledCount = 0 }

    @Test func installedHandlerRunsWhenTheSignalIsRaised() throws {
        installer.install(countHandled, for: [SIGUSR1])
        defer { installer.restoreDefault(for: SIGUSR1) }
        try #require(!isDefaultDisposition(SIGUSR1))

        installer.raise(SIGUSR1)
        waitForHandler()

        #expect(handledCount == 1)
    }

    @Test func restoringDefaultPutsTheDefaultDispositionBack() throws {
        installer.install(countHandled, for: [SIGUSR1])
        try #require(!isDefaultDisposition(SIGUSR1))

        installer.restoreDefault(for: SIGUSR1)

        #expect(isDefaultDisposition(SIGUSR1))
    }

    @Test func raisingUnblocksTheSignalSoItIsDelivered() throws {
        installer.install(countHandled, for: [SIGUSR1])
        defer { installer.restoreDefault(for: SIGUSR1) }
        try #require(!isDefaultDisposition(SIGUSR1))
        block(SIGUSR1)

        installer.raise(SIGUSR1)
        waitForHandler()

        #expect(handledCount == 1)
        #expect(!isBlocked(SIGUSR1))
    }
}
