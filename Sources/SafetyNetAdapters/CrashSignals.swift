import Foundation

public struct CrashSignals: Sendable {
    public let numbers: [Int32] = [SIGSEGV, SIGBUS, SIGILL, SIGTRAP, SIGABRT]

    public init() {}
}
