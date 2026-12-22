import CoreGraphics
import DisplayKernel
import os
import Testing
@testable import BrightnessAdapters

private struct BrightnessCall: Equatable, Sendable {
    let display: CGDirectDisplayID
    let value: Float
}

private struct CallLog: Sendable {
    var smooth: [BrightnessCall] = []
    var instant: [BrightnessCall] = []
}

private let callLog = OSAllocatedUnfairLock(initialState: CallLog())

private func fakeCanChange(_ id: CGDirectDisplayID) -> Bool {
    _ = id
    return true
}

private func fakeGetBrightness(_ id: CGDirectDisplayID, _ value: UnsafeMutablePointer<Float>) -> Int32 {
    _ = id
    value.pointee = 0.5
    return 0
}

private func fakeSetBrightnessSmooth(_ id: CGDirectDisplayID, _ value: Float) -> Int32 {
    callLog.withLock { $0.smooth.append(BrightnessCall(display: id, value: value)) }
    return 0
}

private func fakeSetBrightness(_ id: CGDirectDisplayID, _ value: Float) -> Int32 {
    callLog.withLock { $0.instant.append(BrightnessCall(display: id, value: value)) }
    return 0
}

private func symbolPointer<T>(_ function: T) -> UnsafeMutableRawPointer {
    unsafeBitCast(function, to: UnsafeMutableRawPointer.self)
}

private func makeLookup(
    canChange: Bool = true,
    get: Bool = true,
    smooth: Bool = true,
    instant: Bool = true
) -> (String) -> UnsafeMutableRawPointer? {
    let canChangeFn: @convention(c) (CGDirectDisplayID) -> Bool = fakeCanChange
    let getFn: @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32 = fakeGetBrightness
    let smoothFn: @convention(c) (CGDirectDisplayID, Float) -> Int32 = fakeSetBrightnessSmooth
    let instantFn: @convention(c) (CGDirectDisplayID, Float) -> Int32 = fakeSetBrightness
    return { name in
        switch name {
        case "DisplayServicesCanChangeBrightness": canChange ? symbolPointer(canChangeFn) : nil
        case "DisplayServicesGetBrightness": get ? symbolPointer(getFn) : nil
        case "DisplayServicesSetBrightnessSmooth": smooth ? symbolPointer(smoothFn) : nil
        case "DisplayServicesSetBrightness": instant ? symbolPointer(instantFn) : nil
        default: nil
        }
    }
}

@Suite(.serialized) struct SystemDisplayServicesDriverTests {
    private let main = DisplayID(1)

    init() {
        callLog.withLock { $0 = CallLog() }
    }

    @Test func usesDisplayServicesSetBrightnessEvenWhenSmoothSymbolIsAvailable() {
        let driver = SystemDisplayServicesDriver(lookup: makeLookup(smooth: true, instant: true))

        #expect(driver.isAvailable)
        let status = driver.setBrightness(0.65, for: main)
        let log = callLog.withLock { $0 }

        #expect(status == 0)
        #expect(log.instant == [BrightnessCall(display: 1, value: 0.65)])
        #expect(log.smooth.isEmpty)
    }

    @Test func usesDisplayServicesSetBrightnessWhenSmoothSymbolIsMissing() {
        let driver = SystemDisplayServicesDriver(lookup: makeLookup(smooth: false, instant: true))

        #expect(driver.isAvailable)
        let status = driver.setBrightness(0.4, for: main)
        let log = callLog.withLock { $0 }

        #expect(status == 0)
        #expect(log.instant == [BrightnessCall(display: 1, value: 0.4)])
        #expect(log.smooth.isEmpty)
    }

    @Test func isUnavailableWhenDisplayServicesSetBrightnessIsMissingEvenIfSmoothIsPresent() {
        let driver = SystemDisplayServicesDriver(lookup: makeLookup(smooth: true, instant: false))

        #expect(!driver.isAvailable)
        let status = driver.setBrightness(0.5, for: main)
        let log = callLog.withLock { $0 }

        #expect(status == -1)
        #expect(log.smooth.isEmpty)
        #expect(log.instant.isEmpty)
    }

    @Test func isUnavailableWhenCanChangeBrightnessSymbolIsMissing() {
        let driver = SystemDisplayServicesDriver(lookup: makeLookup(canChange: false))

        #expect(!driver.isAvailable)
    }

    @Test func isUnavailableWhenGetBrightnessSymbolIsMissing() {
        let driver = SystemDisplayServicesDriver(lookup: makeLookup(get: false))

        #expect(!driver.isAvailable)
    }
}
