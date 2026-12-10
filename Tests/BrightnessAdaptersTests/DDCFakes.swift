import DisplayKernel
import Foundation
@testable import BrightnessAdapters

enum DDCEvent: Equatable {
    case write(display: DisplayID, payload: [UInt8])
    case read(display: DisplayID, count: Int)
    case sleep(Duration)
}

final class DDCLog: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: [DDCEvent] = []

    var events: [DDCEvent] { lock.withLock { stored } }

    func append(_ event: DDCEvent) {
        lock.withLock { stored.append(event) }
    }

    func writes(to display: DisplayID) -> [[UInt8]] {
        events.compactMap { event in
            guard case let .write(id, payload) = event, id == display else { return nil }
            return payload
        }
    }

    func clear() {
        lock.withLock { stored.removeAll() }
    }
}

final class FakeDDCTransport: DDCTransport, @unchecked Sendable {
    private let lock = NSLock()
    private let gateCondition = NSCondition()
    private let display: DisplayID
    private let log: DDCLog
    private var scriptedWrites: [Bool] = []
    private var scriptedReads: [[UInt8]?] = []
    private var inFlight = 0
    private var peakInFlight = 0
    private var finished = 0
    private var reads = 0
    private var received: [[UInt8]] = []
    private var gateClosed = false
    private var reply: [UInt8]?

    init(display: DisplayID, log: DDCLog, reply: [UInt8]? = nil) {
        self.display = display
        self.log = log
        self.reply = reply
    }

    var peakConcurrentCalls: Int { lock.withLock { peakInFlight } }
    var finishedWrites: Int { lock.withLock { finished } }
    var readCount: Int { lock.withLock { reads } }
    var receivedWrites: [[UInt8]] { lock.withLock { received } }

    func script(writes: [Bool]) { lock.withLock { scriptedWrites = writes } }
    func script(reads: [[UInt8]?]) { lock.withLock { scriptedReads = reads } }
    func setReply(_ bytes: [UInt8]?) { lock.withLock { reply = bytes } }

    func closeGate() { gateCondition.withLock { gateClosed = true } }

    func openGate() {
        gateCondition.withLock {
            gateClosed = false
            gateCondition.broadcast()
        }
    }

    func write(_ payload: [UInt8]) -> Bool {
        let result = lock.withLock { () -> Bool in
            enter()
            received.append(payload)
            return scriptedWrites.isEmpty ? true : scriptedWrites.removeFirst()
        }
        log.append(.write(display: display, payload: payload))
        waitForGate()
        Thread.sleep(forTimeInterval: 0.005)
        lock.withLock {
            inFlight -= 1
            finished += 1
        }
        return result
    }

    func read(count: Int) -> [UInt8]? {
        let result = lock.withLock { () -> [UInt8]? in
            enter()
            reads += 1
            return scriptedReads.isEmpty ? reply : scriptedReads.removeFirst()
        }
        log.append(.read(display: display, count: count))
        Thread.sleep(forTimeInterval: 0.005)
        lock.withLock { inFlight -= 1 }
        return result
    }

    private func enter() {
        inFlight += 1
        peakInFlight = max(peakInFlight, inFlight)
    }

    private func waitForGate() {
        let deadline = Date().addingTimeInterval(3)
        gateCondition.withLock {
            while gateClosed, gateCondition.wait(until: deadline) {}
        }
    }
}

final class FakeDDCProvider: DDCTransportProvider, @unchecked Sendable {
    private let lock = NSLock()
    private var transports: [DisplayID: FakeDDCTransport] = [:]

    func attach(_ transport: FakeDDCTransport, to id: DisplayID) {
        lock.withLock { transports[id] = transport }
    }

    func transport(for id: DisplayID) -> DDCTransport? {
        lock.withLock { transports[id] }
    }
}

@MainActor
func waitUntil(timeout: Duration = .seconds(2), _ condition: @MainActor () -> Bool) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now + timeout
    while !condition() {
        guard clock.now < deadline else { return false }
        try? await Task.sleep(for: .milliseconds(10))
    }
    return true
}

func pause(_ duration: Duration) async {
    try? await Task.sleep(for: duration)
}

final class OutcomeBox: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: Bool?

    var value: Bool? { lock.withLock { stored } }

    func record(_ value: Bool) { lock.withLock { stored = value } }
}

@MainActor
func writeAndWait(_ worker: DDCWorker, level: Double, for display: DisplayID) async -> Bool? {
    let outcome = OutcomeBox()
    worker.enqueueWrite(level: .init(level), for: display) { outcome.record($0) }
    _ = await waitUntil { outcome.value != nil }
    return outcome.value
}

enum DDCSample {
    static let brightnessCode: UInt8 = 0x10
    static let reply100of50: [UInt8] = [0x6E, 0x88, 0x02, 0x00, 0x10, 0x00, 0x00, 0x64, 0x00, 0x32, 0xF2]
    static let reply255of128: [UInt8] = [0x6E, 0x88, 0x02, 0x00, 0x10, 0x00, 0x00, 0xFF, 0x00, 0x80, 0xDB]
    static let replyWithMaximumZero: [UInt8] = [0x6E, 0x88, 0x02, 0x00, 0x10, 0x00, 0x00, 0x00, 0x00, 0x32, 0x96]
    static let garbage: [UInt8] = [0x00, 0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x08, 0x09, 0x0A]
    static let packetSet20: [UInt8] = [0x84, 0x03, 0x10, 0x00, 0x14, 0xBC]
    static let packetSet50: [UInt8] = [0x84, 0x03, 0x10, 0x00, 0x32, 0x9A]
    static let packetSet80: [UInt8] = [0x84, 0x03, 0x10, 0x00, 0x50, 0xF8]
    static let packetSet128: [UInt8] = [0x84, 0x03, 0x10, 0x00, 0x80, 0x28]
}
