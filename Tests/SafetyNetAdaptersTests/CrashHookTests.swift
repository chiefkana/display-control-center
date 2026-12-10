import Foundation
@testable import SafetyNetAdapters
import Testing

private let crashSignals: [Int32] = [SIGSEGV, SIGBUS, SIGILL, SIGTRAP, SIGABRT]

@Suite(.serialized)
struct CrashHookTests {
    private let log = EventLog()
    private let installer: FakeSignalInstaller

    init() { installer = FakeSignalInstaller(log: log) }

    private func hook(restore: @escaping @Sendable () throws -> Void) -> CrashHook {
        CrashHook(installer: installer, restore: restore)
    }

    private func crash(_ signal: Int32) throws {
        let handler = try #require(installer.handler)
        handler(signal)
    }

    @Test func installingRegistersTheHandlerForExactlyTheFiveCrashSignals() {
        let hook = hook { [log] in log.record(.restore) }

        hook.install()

        #expect(installer.handler != nil)
        #expect(Set(installer.signals) == Set(crashSignals))
        #expect(installer.signals.count == 5)
    }

    @Test func installingDoesNotRestoreDisplays() {
        let hook = hook { [log] in log.record(.restore) }

        hook.install()

        #expect(log.events.isEmpty)
    }

    @Test(arguments: crashSignals)
    func crashSignalRestoresThenRestoresDefaultThenReRaisesInOrder(signal: Int32) throws {
        let hook = hook { [log] in log.record(.restore) }
        hook.install()

        try crash(signal)

        #expect(log.events.filter { $0 != .deadlineArmed(2) } == [.restore, .restoredDefault(signal), .raised(signal)])
    }

    @Test func crashSignalWhileRestoringDoesNotRestoreTwice() throws {
        let installer = installer
        let hook = hook { [log] in
            log.record(.restore)
            installer.handler?(SIGABRT)
        }
        hook.install()

        try crash(SIGSEGV)

        #expect(log.count(.restore) == 1)
        #expect(log.events.contains(.raised(SIGSEGV)))
    }

    @Test func restoreFailureDoesNotPreventTheReRaise() throws {
        let hook = hook { [log] in
            log.record(.restore)
            throw RestoreFailure()
        }
        hook.install()

        try crash(SIGBUS)

        #expect(log.events.filter { $0 != .deadlineArmed(2) } == [.restore, .restoredDefault(SIGBUS), .raised(SIGBUS)])
    }

    @Test func crashSignalArmsTheTwoSecondDeadlineBeforeRestoring() throws {
        let hook = hook { [log] in log.record(.restore) }
        hook.install()

        try crash(SIGSEGV)

        let armed = try #require(log.events.firstIndex(of: .deadlineArmed(2)))
        let restored = try #require(log.events.firstIndex(of: .restore))
        #expect(armed < restored)
    }

    @Test func crashHandledAfterUninstallRunsNoRestore() throws {
        let hook = hook { [log] in log.record(.restore) }
        hook.install()
        let handler = try #require(installer.handler)
        hook.uninstall()
        let eventsBefore = log.events

        handler(SIGSEGV)

        #expect(log.count(.restore) == 0)
        #expect(log.events == eventsBefore)
    }

    @Test func uninstallingRestoresTheDefaultDispositionOfEveryCrashSignal() {
        let hook = hook { [log] in log.record(.restore) }
        hook.install()

        hook.uninstall()

        let restored = Set(crashSignals.filter { log.events.contains(.restoredDefault($0)) })
        #expect(restored == Set(crashSignals))
        #expect(log.count(.restore) == 0)
        #expect(!log.events.contains { if case .raised = $0 { true } else { false } })
    }
}
