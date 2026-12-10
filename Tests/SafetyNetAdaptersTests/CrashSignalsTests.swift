import Foundation
@testable import SafetyNetAdapters
import Testing

struct CrashSignalsTests {
    @Test func listsExactlyTheFiveCrashSignals() {
        let numbers = CrashSignals().numbers

        #expect(numbers.count == 5)
        #expect(Set(numbers) == [SIGSEGV, SIGBUS, SIGILL, SIGTRAP, SIGABRT])
    }
}
