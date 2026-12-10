import CoreGraphics
import DisplayKernel
@testable import DisplayPowerAdapters
import Foundation
import Testing

private final class RecordingDriver: DisplayConfigurationDriver, @unchecked Sendable {
    enum Call: Equatable {
        case begin
        case configure(DisplayID, enabled: Bool)
        case complete(CGConfigureOption)
        case cancel
    }

    private let lock = NSLock()
    private var recorded: [Call] = []
    var failingConfigures: [DisplayID: CGError] = [:]
    var symbolMissing = false

    var calls: [Call] { lock.withLock { recorded } }

    private func record(_ call: Call) { lock.withLock { recorded.append(call) } }

    func begin() -> (config: CGDisplayConfigRef?, status: CGError) {
        record(.begin)
        return (nil, .success)
    }

    func configure(_ config: CGDisplayConfigRef?, display: DisplayID, enabled: Bool) throws(PowerSwitchError) -> CGError {
        record(.configure(display, enabled: enabled))
        if symbolMissing { throw .symbolUnavailable }
        return failingConfigures[display] ?? .success
    }

    func complete(_ config: CGDisplayConfigRef?, option: CGConfigureOption) -> CGError {
        record(.complete(option))
        return .success
    }

    func cancel(_ config: CGDisplayConfigRef?) { record(.cancel) }
}

@Suite struct CrashSafeDisplayEnablerTests {
    private let main = DisplayID(1)
    private let dell = DisplayID(4)
    private let second = DisplayID(5)
    private let driver = RecordingDriver()

    private func enabler(knowing ids: [DisplayID]) -> CrashSafeDisplayEnabler {
        CrashSafeDisplayEnabler(driver: driver, knownIDs: { ids })
    }

    private func enableTransaction(_ id: DisplayID) -> [RecordingDriver.Call] {
        [.begin, .configure(id, enabled: true), .complete(.forSession)]
    }

    @Test func enablingAllEnablesEveryKnownDisplayForTheSession() throws {
        try enabler(knowing: [main, dell]).enableAll()

        #expect(driver.calls == enableTransaction(main) + enableTransaction(dell))
    }

    @Test func enablingAllAttemptsEveryKnownDisplayEvenWhenAnEarlierOneFails() {
        driver.failingConfigures[dell] = .illegalArgument

        _ = try? enabler(knowing: [dell, second]).enableAll()

        #expect(driver.calls.contains(.configure(second, enabled: true)))
        #expect(driver.calls.last == .complete(.forSession))
    }

    @Test func enablingAllRethrowsTheFirstErrorAfterTryingEveryDisplay() {
        driver.failingConfigures[dell] = .illegalArgument
        driver.failingConfigures[second] = .failure

        #expect(throws: PowerSwitchError.configurationFailed(step: .configure, code: CGError.illegalArgument.rawValue)) {
            try enabler(knowing: [dell, second]).enableAll()
        }
        #expect(driver.calls.contains(.configure(second, enabled: true)))
    }

    @Test func enablingAllAttemptsEachDisplayOnceWhenIDsRepeat() throws {
        try enabler(knowing: [dell, main, dell, main]).enableAll()

        #expect(driver.calls == enableTransaction(dell) + enableTransaction(main))
    }

    @Test func failedConfigureCancelsItsTransactionAndSkipsComplete() {
        driver.failingConfigures[dell] = .illegalArgument

        _ = try? enabler(knowing: [dell]).enableAll()

        #expect(driver.calls == [.begin, .configure(dell, enabled: true), .cancel])
    }

    @Test func missingSkyLightSymbolIsReportedAndCancelsTheTransaction() {
        driver.symbolMissing = true

        #expect(throws: PowerSwitchError.symbolUnavailable) {
            try enabler(knowing: [dell]).enableAll()
        }
        #expect(driver.calls == [.begin, .configure(dell, enabled: true), .cancel])
    }

    @Test func enablingAllWithNoKnownDisplaysDoesNothing() throws {
        try enabler(knowing: []).enableAll()

        #expect(driver.calls.isEmpty)
    }
}
