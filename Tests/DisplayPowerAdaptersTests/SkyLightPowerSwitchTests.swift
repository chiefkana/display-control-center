import CoreGraphics
import DisplayKernel
@testable import DisplayPowerAdapters
import Testing

private final class RecordingDriver: DisplayConfigurationDriver, @unchecked Sendable {
    enum Call: Equatable {
        case begin
        case configure(DisplayID, enabled: Bool)
        case complete(CGConfigureOption)
        case cancel
    }

    var calls: [Call] = []
    var beginStatus: CGError = .success
    var configureStatus: CGError = .success
    var configureThrows: PowerSwitchError?
    var completeStatus: CGError = .success

    func begin() -> (config: CGDisplayConfigRef?, status: CGError) {
        calls.append(.begin)
        return (nil, beginStatus)
    }

    func configure(_ config: CGDisplayConfigRef?, display: DisplayID, enabled: Bool) throws(PowerSwitchError) -> CGError {
        calls.append(.configure(display, enabled: enabled))
        if let configureThrows { throw configureThrows }
        return configureStatus
    }

    func complete(_ config: CGDisplayConfigRef?, option: CGConfigureOption) -> CGError {
        calls.append(.complete(option))
        return completeStatus
    }

    func cancel(_ config: CGDisplayConfigRef?) {
        calls.append(.cancel)
    }
}

@MainActor
@Suite struct SkyLightPowerSwitchTests {
    private let dell = DisplayID(4)
    private let driver = RecordingDriver()

    private func makeSwitch() -> SkyLightPowerSwitch {
        SkyLightPowerSwitch(driver: driver)
    }

    @Test func disablingBeginsConfiguresOffAndCompletesForSession() throws {
        try makeSwitch().disable(dell)

        #expect(driver.calls == [.begin, .configure(dell, enabled: false), .complete(.forSession)])
    }

    @Test func enablingBeginsConfiguresOnAndCompletesForSession() throws {
        try makeSwitch().enable(dell)

        #expect(driver.calls == [.begin, .configure(dell, enabled: true), .complete(.forSession)])
    }

    @Test func failedConfigureCancelsTheTransactionAndReportsTheCode() {
        driver.configureStatus = .illegalArgument

        #expect(throws: PowerSwitchError.configurationFailed(step: .configure, code: CGError.illegalArgument.rawValue)) {
            try makeSwitch().disable(dell)
        }
        #expect(driver.calls == [.begin, .configure(dell, enabled: false), .cancel])
    }

    @Test func missingSkyLightSymbolCancelsTheTransactionAndReportsIt() {
        driver.configureThrows = .symbolUnavailable

        #expect(throws: PowerSwitchError.symbolUnavailable) {
            try makeSwitch().disable(dell)
        }
        #expect(driver.calls == [.begin, .configure(dell, enabled: false), .cancel])
    }

    @Test func failedBeginReportsTheCodeAndTouchesNothingElse() {
        driver.beginStatus = .failure

        #expect(throws: PowerSwitchError.configurationFailed(step: .begin, code: CGError.failure.rawValue)) {
            try makeSwitch().enable(dell)
        }
        #expect(driver.calls == [.begin])
    }

    @Test func failedCompleteReportsTheCodeWithoutCancelling() {
        driver.completeStatus = .cannotComplete

        #expect(throws: PowerSwitchError.configurationFailed(step: .complete, code: CGError.cannotComplete.rawValue)) {
            try makeSwitch().enable(dell)
        }
        #expect(driver.calls == [.begin, .configure(dell, enabled: true), .complete(.forSession)])
    }
}
