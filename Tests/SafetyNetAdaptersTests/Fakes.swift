import Foundation
@testable import SafetyNetAdapters

enum CrashEvent: Equatable {
    case deadlineArmed(UInt32)
    case restore
    case restoredDefault(Int32)
    case raised(Int32)
}

struct RestoreFailure: Error {}

final class EventLog: @unchecked Sendable {
    private let lock = NSLock()
    private var recorded: [CrashEvent] = []

    var events: [CrashEvent] { lock.withLock { recorded } }
    func record(_ event: CrashEvent) { lock.withLock { recorded.append(event) } }
    func count(_ event: CrashEvent) -> Int { events.filter { $0 == event }.count }
}

final class FakeSignalInstaller: SignalInstaller, @unchecked Sendable {
    private let lock = NSLock()
    private var installedHandler: SignalHandler?
    private var installedSignals: [Int32] = []
    let log: EventLog

    init(log: EventLog) { self.log = log }

    var handler: SignalHandler? { lock.withLock { installedHandler } }
    var signals: [Int32] { lock.withLock { installedSignals } }

    func install(_ handler: SignalHandler, for signals: [Int32]) {
        lock.withLock {
            installedHandler = handler
            installedSignals = signals
        }
    }

    func restoreDefault(for signal: Int32) { log.record(.restoredDefault(signal)) }
    func raise(_ signal: Int32) { log.record(.raised(signal)) }
    func armDeadline(seconds: UInt32) { log.record(.deadlineArmed(seconds)) }
}
