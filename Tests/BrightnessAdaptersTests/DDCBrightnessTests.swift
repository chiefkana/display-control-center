import Brightness
import DisplayKernel
import Foundation
import Testing
@testable import BrightnessAdapters

@MainActor
private final class FailureRecorder {
    var failures: [(display: DisplayID, error: BrightnessError)] = []

    func record(_ display: DisplayID, _ error: BrightnessError) {
        failures.append((display, error))
    }
}

@MainActor
@Suite struct DDCBrightnessTests {
    private let dell = DisplayID(4)
    private let lg = DisplayID(5)
    private let main = DisplayID(1)
    private let log = DDCLog()
    private let provider = FakeDDCProvider()
    private let recorder = FailureRecorder()

    private func makeBrightness() -> DDCBrightness {
        let log = log
        let worker = DDCWorker(provider: provider, sleep: { log.append(.sleep($0)) })
        let recorder = recorder
        return DDCBrightness(worker: worker, onWriteFailure: { recorder.record($0, $1) })
    }

    @discardableResult
    private func attach(_ id: DisplayID, reply: [UInt8]? = DDCSample.reply100of50) -> FakeDDCTransport {
        let transport = FakeDDCTransport(display: id, log: log, reply: reply)
        provider.attach(transport, to: id)
        return transport
    }

    @Test func noDisplayIsControllableBeforeAnyProbe() {
        attach(dell)

        #expect(!makeBrightness().isControllable(dell))
    }

    @Test func aDisplayIsControllableAfterASuccessfulProbe() async {
        attach(dell)
        let brightness = makeBrightness()

        await brightness.probe([dell])

        #expect(brightness.isControllable(dell))
    }

    @Test func aDisplayWhoseProbeFailedIsNotControllable() async {
        attach(dell, reply: nil)
        let brightness = makeBrightness()

        await brightness.probe([dell])

        #expect(!brightness.isControllable(dell))
    }

    @Test func aDisplayWithoutADDCServiceIsNotControllable() async {
        let brightness = makeBrightness()

        await brightness.probe([main])

        #expect(!brightness.isControllable(main))
    }

    @Test func probingSeveralDisplaysFillsEachOneSeparately() async {
        attach(dell)
        attach(lg, reply: nil)
        let brightness = makeBrightness()

        await brightness.probe([dell, lg, main])

        #expect(brightness.isControllable(dell))
        #expect(!brightness.isControllable(lg))
        #expect(!brightness.isControllable(main))
    }

    @Test func isControllableAndLevelDoNoDDCIO() async {
        attach(dell)
        let brightness = makeBrightness()
        await brightness.probe([dell])
        let before = log.events.count

        _ = brightness.isControllable(dell)
        _ = brightness.level(of: dell)

        #expect(log.events.count == before)
    }

    @Test func levelIsTheCachedCurrentValueOverTheMaximum() async {
        attach(dell)
        let brightness = makeBrightness()

        await brightness.probe([dell])

        #expect(brightness.level(of: dell) == BrightnessLevel(0.5))
    }

    @Test func levelUsesTheProbedMaximum() async {
        attach(dell, reply: DDCSample.reply255of128)
        let brightness = makeBrightness()

        await brightness.probe([dell])

        #expect(brightness.level(of: dell) == BrightnessLevel(128.0 / 255.0))
    }

    @Test func levelIsNilForADisplayThatIsNotControllable() async {
        attach(dell, reply: nil)
        let brightness = makeBrightness()

        await brightness.probe([dell])

        #expect(brightness.level(of: dell) == nil)
    }

    @Test func levelReflectsTheLastSetLevelImmediately() async throws {
        attach(dell)
        let brightness = makeBrightness()
        await brightness.probe([dell])

        try brightness.set(BrightnessLevel(0.3), for: dell)

        #expect(brightness.level(of: dell) == BrightnessLevel(0.3))
    }

    @Test func setSendsTheScaledLevelToTheDisplay() async throws {
        let transport = attach(dell)
        let brightness = makeBrightness()
        await brightness.probe([dell])
        log.clear()

        try brightness.set(BrightnessLevel(0.5), for: dell)

        #expect(await waitUntil { transport.finishedWrites == 2 })
        #expect(log.writes(to: dell) == [DDCSample.packetSet50])
    }

    @Test func setOnADisplayThatIsNotControllableThrowsAndSendsNothing() async {
        attach(dell, reply: nil)
        let brightness = makeBrightness()
        await brightness.probe([dell])
        log.clear()

        #expect(throws: BrightnessError.notControllable) {
            try brightness.set(BrightnessLevel(0.5), for: dell)
        }
        await pause(.milliseconds(100))
        #expect(log.events.isEmpty)
    }

    @Test func setBeforeAnyProbeThrowsNotControllableAndSendsNothing() async {
        attach(dell)

        #expect(throws: BrightnessError.notControllable) {
            try makeBrightness().set(BrightnessLevel(0.5), for: dell)
        }
        await pause(.milliseconds(100))
        #expect(log.events.isEmpty)
    }

    @Test func setReturnsBeforeABlockedTransportFinishesAndTheWriteStillHappensAfterRelease() async throws {
        let transport = attach(dell)
        let brightness = makeBrightness()
        await brightness.probe([dell])
        let finishedAfterProbe = transport.finishedWrites
        transport.closeGate()

        try brightness.set(BrightnessLevel(0.5), for: dell)

        #expect(transport.finishedWrites == finishedAfterProbe)
        transport.openGate()
        #expect(await waitUntil { transport.finishedWrites == finishedAfterProbe + 1 })
        #expect(log.writes(to: dell).last == DDCSample.packetSet50)
    }

    @Test func aBurstOfSetsReachesTheTransportInOrderAndNeverBlocks() async throws {
        let transport = attach(dell)
        let brightness = makeBrightness()
        await brightness.probe([dell])
        let finishedAfterProbe = transport.finishedWrites
        transport.closeGate()

        for level in [0.2, 0.5, 0.8] {
            try brightness.set(BrightnessLevel(level), for: dell)
        }

        #expect(brightness.level(of: dell) == BrightnessLevel(0.8))
        #expect(transport.finishedWrites == finishedAfterProbe)
        transport.openGate()
        #expect(await waitUntil { transport.finishedWrites == finishedAfterProbe + 3 })
        #expect(transport.receivedWrites.suffix(3) == [DDCSample.packetSet20, DDCSample.packetSet50, DDCSample.packetSet80])
    }

    @Test func aDisplayThatStopsAnsweringOnReplugIsNoLongerControllable() async {
        let transport = attach(dell)
        let brightness = makeBrightness()
        await brightness.probe([dell])
        #expect(brightness.isControllable(dell))
        transport.setReply(nil)

        await brightness.probe([dell])

        #expect(!brightness.isControllable(dell))
        #expect(brightness.level(of: dell) == nil)
        #expect(brightness.probeResult(for: dell) == .unsupported)
        #expect(throws: BrightnessError.notControllable) {
            try brightness.set(BrightnessLevel(0.5), for: dell)
        }
    }

    @Test func aDisplayThatComesBackWithAnotherMaximumWritesScaledByTheNewMaximum() async throws {
        let transport = attach(dell, reply: nil)
        let brightness = makeBrightness()
        await brightness.probe([dell])
        #expect(!brightness.isControllable(dell))
        transport.setReply(DDCSample.reply255of128)

        await brightness.probe([dell])
        try brightness.set(BrightnessLevel(0.5), for: dell)

        #expect(brightness.isControllable(dell))
        #expect(await waitUntil { transport.receivedWrites.last == DDCSample.packetSet128 })
    }

    @Test func probeResultExposesTheRawMaximumAndCurrentValues() async {
        attach(dell, reply: DDCSample.reply255of128)
        let brightness = makeBrightness()

        await brightness.probe([dell])

        #expect(brightness.probeResult(for: dell) == .supported(maximum: 255, current: 128))
    }

    @Test func probeResultIsNilForADisplayThatWasNeverProbed() {
        #expect(makeBrightness().probeResult(for: dell) == nil)
    }

    @Test func aDisplayThatFailedWritesTwiceWritesThroughTheNewTransportAfterAReprobe() async throws {
        let stale = attach(dell)
        let brightness = makeBrightness()
        await brightness.probe([dell])
        stale.script(writes: [false, false])
        try brightness.set(BrightnessLevel(0.2), for: dell)
        #expect(await waitUntil { !recorder.failures.isEmpty })
        let fresh = attach(dell)

        await brightness.probe([dell])
        try brightness.set(BrightnessLevel(0.5), for: dell)

        #expect(await waitUntil { fresh.receivedWrites.last == DDCSample.packetSet50 })
        #expect(stale.receivedWrites.filter { $0 == DDCSample.packetSet50 }.isEmpty)
    }

    @Test func aWriteFailingAfterItsRetryIsReportedThroughTheCallback() async throws {
        let transport = attach(dell)
        let brightness = makeBrightness()
        await brightness.probe([dell])
        transport.script(writes: [false, false])

        try brightness.set(BrightnessLevel(0.5), for: dell)

        #expect(await waitUntil { !recorder.failures.isEmpty })
        #expect(recorder.failures.map(\.display) == [dell])
        #expect(recorder.failures.map(\.error) == [.ddcWriteFailed])
    }

    @Test func setDoesNotThrowWhenTheWriteLaterFails() async throws {
        let transport = attach(dell)
        let brightness = makeBrightness()
        await brightness.probe([dell])
        transport.script(writes: [false, false])

        try brightness.set(BrightnessLevel(0.5), for: dell)
    }

    @Test func aSuccessfulWriteReportsNoFailure() async throws {
        let transport = attach(dell)
        let brightness = makeBrightness()
        await brightness.probe([dell])

        try brightness.set(BrightnessLevel(0.5), for: dell)

        #expect(await waitUntil { transport.finishedWrites == 2 })
        await pause(.milliseconds(50))
        #expect(recorder.failures.isEmpty)
    }

    @Test func aRetriedWriteThatSucceedsReportsNoFailure() async throws {
        let transport = attach(dell)
        let brightness = makeBrightness()
        await brightness.probe([dell])
        transport.script(writes: [false, true])

        try brightness.set(BrightnessLevel(0.5), for: dell)

        #expect(await waitUntil { transport.finishedWrites == 3 })
        await pause(.milliseconds(50))
        #expect(recorder.failures.isEmpty)
    }
}
