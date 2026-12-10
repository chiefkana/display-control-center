import Brightness
import DisplayKernel
import Foundation
import Testing
@testable import BrightnessAdapters

private func isSleep(_ event: DDCEvent) -> Bool {
    if case .sleep = event { return true }
    return false
}

@MainActor
@Suite struct DDCWorkerTests {
    private let dell = DisplayID(4)
    private let lg = DisplayID(5)
    private let log = DDCLog()
    private let provider = FakeDDCProvider()

    private func makeWorker() -> DDCWorker {
        let log = log
        return DDCWorker(provider: provider, sleep: { log.append(.sleep($0)) })
    }

    @discardableResult
    private func attach(_ id: DisplayID, reply: [UInt8]? = DDCSample.reply100of50) -> FakeDDCTransport {
        let transport = FakeDDCTransport(display: id, log: log, reply: reply)
        provider.attach(transport, to: id)
        return transport
    }

    private func readsFollowASleep(of delay: Duration) -> Bool {
        let events = log.events
        return events.indices.allSatisfy { index in
            guard case .read = events[index] else { return true }
            return index > 0 && events[index - 1] == .sleep(delay)
        }
    }

    @Test func probeAsksForLuminanceWaitsFiftyMillisecondsThenReadsElevenBytes() async {
        attach(dell)

        _ = await makeWorker().probe(dell)

        #expect(log.events == [
            .write(display: dell, payload: DDCPacket.getVCP(0x10)),
            .sleep(.milliseconds(50)),
            .read(display: dell, count: 11),
        ])
    }

    @Test func probeReportsTheMaximumAndCurrentLuminance() async {
        attach(dell)

        #expect(await makeWorker().probe(dell) == .supported(maximum: 100, current: 50))
    }

    @Test func probeIsUnsupportedWhenTheDisplayHasNoTransport() async {
        #expect(await makeWorker().probe(dell) == .unsupported)
    }

    @Test func probeIsUnsupportedWhenTheRequestWriteFails() async {
        attach(dell).script(writes: [false, false, false])

        #expect(await makeWorker().probe(dell) == .unsupported)
    }

    @Test func probeIsUnsupportedWhenTheReplyReadFailsEveryTime() async {
        attach(dell, reply: nil)

        #expect(await makeWorker().probe(dell) == .unsupported)
    }

    @Test func probeIsUnsupportedWhenTheReplyIsBadEveryTime() async {
        attach(dell, reply: DDCSample.garbage)

        #expect(await makeWorker().probe(dell) == .unsupported)
    }

    @Test func probeSucceedsWhenALaterAttemptWithinThreeGetsAGoodReply() async {
        let transport = attach(dell)
        transport.script(reads: [[], DDCSample.garbage, DDCSample.reply100of50])

        #expect(await makeWorker().probe(dell) == .supported(maximum: 100, current: 50))
        #expect(transport.readCount == 3)
    }

    @Test func probeSucceedsOnTheSecondAttemptAfterANilRead() async {
        let transport = attach(dell)
        transport.script(reads: [nil, DDCSample.reply100of50])

        #expect(await makeWorker().probe(dell) == .supported(maximum: 100, current: 50))
        #expect(transport.readCount == 2)
    }

    @Test func probeGivesUpAfterThreeFailedAttempts() async {
        let transport = attach(dell)
        transport.script(reads: [nil, [], DDCSample.garbage, DDCSample.reply100of50])

        #expect(await makeWorker().probe(dell) == .unsupported)
        #expect(transport.readCount == 3)
    }

    @Test func everyProbeReadFollowsAFiftyMillisecondSleepThroughTheInjectedSleep() async {
        let transport = attach(dell)
        transport.script(reads: [nil, DDCSample.garbage, DDCSample.reply100of50])

        _ = await makeWorker().probe(dell)

        #expect(log.events.contains { if case .read = $0 { true } else { false } })
        #expect(readsFollowASleep(of: .milliseconds(50)))
    }

    @Test func probeIsUnsupportedWhenTheReportedMaximumIsZero() async {
        attach(dell, reply: DDCSample.replyWithMaximumZero)

        #expect(await makeWorker().probe(dell) == .unsupported)
    }

    @Test func writeScalesTheLevelByTheMaximumFromTheProbe() async {
        attach(dell, reply: DDCSample.reply255of128)
        let worker = makeWorker()
        _ = await worker.probe(dell)
        log.clear()

        let written = await writeAndWait(worker, level: 0.5, for: dell)

        #expect(written == true)
        #expect(log.writes(to: dell) == [DDCSample.packetSet128])
    }

    @Test func writeDefaultsTheMaximumToOneHundredWhenNotProbed() async {
        attach(dell)

        let written = await writeAndWait(makeWorker(), level: 0.5, for: dell)

        #expect(written == true)
        #expect(log.writes(to: dell) == [DDCSample.packetSet50])
    }

    @Test func writeFailsWhenTheDisplayHasNoTransport() async {
        #expect(await writeAndWait(makeWorker(), level: 0.5, for: dell) == false)
    }

    @Test func aFailedWriteIsRetriedOnceAfterASleepAndThenSucceeds() async {
        attach(dell).script(writes: [false, true])

        let written = await writeAndWait(makeWorker(), level: 0.5, for: dell)

        #expect(written == true)
        let packet = DDCSample.packetSet50
        let events = log.events
        #expect(events.count == 3)
        #expect(events.first == .write(display: dell, payload: packet))
        #expect(events.last == .write(display: dell, payload: packet))
        #expect(events.dropFirst().first.map(isSleep) == true)
    }

    @Test func aWriteThatFailsTwiceIsReportedAsFailedAfterExactlyTwoAttempts() async {
        attach(dell).script(writes: [false, false, true])

        let written = await writeAndWait(makeWorker(), level: 0.5, for: dell)

        #expect(written == false)
        #expect(log.writes(to: dell).count == 2)
    }

    @Test func aWriteAfterADoubleFailureLandsOnTheTransportTheProviderHandsOutNext() async {
        let stale = attach(dell)
        stale.script(writes: [false, false])
        let worker = makeWorker()
        _ = await writeAndWait(worker, level: 0.2, for: dell)
        let fresh = attach(dell)

        let written = await writeAndWait(worker, level: 0.5, for: dell)

        #expect(written == true)
        #expect(stale.receivedWrites == [DDCSample.packetSet20, DDCSample.packetSet20])
        #expect(fresh.receivedWrites == [DDCSample.packetSet50])
    }

    @Test func threeWritesForOneDisplayRunInSubmissionOrder() async {
        let transport = attach(dell)
        let worker = makeWorker()

        worker.enqueueWrite(level: BrightnessLevel(0.2), for: dell) { _ in }
        worker.enqueueWrite(level: BrightnessLevel(0.5), for: dell) { _ in }
        worker.enqueueWrite(level: BrightnessLevel(0.8), for: dell) { _ in }

        #expect(await waitUntil { transport.finishedWrites == 3 })
        #expect(log.writes(to: dell) == [DDCSample.packetSet20, DDCSample.packetSet50, DDCSample.packetSet80])
    }

    @Test func writesForOneDisplayNeverOverlap() async {
        let transport = attach(dell)
        let worker = makeWorker()

        for level in [0.2, 0.5, 0.8] {
            worker.enqueueWrite(level: BrightnessLevel(level), for: dell) { _ in }
        }

        #expect(await waitUntil { transport.finishedWrites == 3 })
        #expect(transport.peakConcurrentCalls == 1)
    }

    @Test func aFailedWriteIsRetriedBeforeTheNextQueuedWriteStarts() async {
        let transport = attach(dell)
        transport.script(writes: [false, true, true])
        let worker = makeWorker()

        worker.enqueueWrite(level: BrightnessLevel(0.2), for: dell) { _ in }
        worker.enqueueWrite(level: BrightnessLevel(0.5), for: dell) { _ in }

        #expect(await waitUntil { transport.finishedWrites == 3 })
        #expect(transport.receivedWrites == [DDCSample.packetSet20, DDCSample.packetSet20, DDCSample.packetSet50])
    }

    @Test func aProbeRacingAQueuedWriteOnTheSameDisplayNeverOverlapsIt() async {
        let transport = attach(dell)
        transport.closeGate()
        let worker = makeWorker()
        worker.enqueueWrite(level: BrightnessLevel(0.5), for: dell) { _ in }
        #expect(await waitUntil { transport.receivedWrites.count == 1 })

        let probing = Task { await worker.probe(dell) }
        await pause(.milliseconds(50))
        transport.openGate()

        #expect(await probing.value == .supported(maximum: 100, current: 50))
        #expect(await waitUntil { transport.finishedWrites == 2 })
        #expect(transport.peakConcurrentCalls == 1)
    }

    @Test func aBlockedDisplayDoesNotBlockAnotherDisplaysWrites() async {
        let blocked = attach(dell)
        let free = attach(lg)
        blocked.closeGate()
        let worker = makeWorker()

        worker.enqueueWrite(level: BrightnessLevel(0.5), for: dell) { _ in }
        #expect(await waitUntil { blocked.receivedWrites.count == 1 })
        worker.enqueueWrite(level: BrightnessLevel(0.5), for: lg) { _ in }

        #expect(await waitUntil { free.finishedWrites == 1 })
        #expect(blocked.finishedWrites == 0)
        blocked.openGate()
        #expect(await waitUntil { blocked.finishedWrites == 1 })
    }

    @Test func enqueuedWriteReportsItsFailureToTheCompletion() async {
        attach(dell).script(writes: [false, false])

        #expect(await writeAndWait(makeWorker(), level: 0.5, for: dell) == false)
    }

    @Test func enqueuedWriteReportsItsSuccessToTheCompletion() async {
        attach(dell)

        #expect(await writeAndWait(makeWorker(), level: 0.5, for: dell) == true)
    }
}
