import Brightness
import DisplayKernel
import Foundation

private final class DisplayChannel: @unchecked Sendable {
    let queue: DispatchQueue
    var transport: DDCTransport?
    var maximum: UInt16 = 100

    init(id: DisplayID) {
        queue = DispatchQueue(label: "screen-control.ddc.\(id.rawValue)")
    }
}

private final class DisplayChannels: @unchecked Sendable {
    private let lock = NSLock()
    private var channels: [DisplayID: DisplayChannel] = [:]

    func channel(for id: DisplayID) -> DisplayChannel {
        lock.withLock {
            if let existing = channels[id] { return existing }
            let created = DisplayChannel(id: id)
            channels[id] = created
            return created
        }
    }
}

final class DDCWorker: Sendable {
    private static let luminanceCode: UInt8 = 0x10
    private static let replyLength = 11
    private static let replyDelay: Duration = .milliseconds(50)
    private static let probeAttempts = 3
    private static let retryDelay: Duration = .milliseconds(20)

    private let provider: DDCTransportProvider
    private let sleep: @Sendable (Duration) -> Void
    private let channels = DisplayChannels()

    init(provider: DDCTransportProvider, sleep: @escaping @Sendable (Duration) -> Void) {
        self.provider = provider
        self.sleep = sleep
    }

    func probe(_ id: DisplayID) async -> DDCProbeResult {
        await run(on: id) { channel in self.performProbe(id, on: channel) }
    }

    func enqueueWrite(level: BrightnessLevel, for id: DisplayID, completion: @escaping @Sendable (Bool) -> Void) {
        let channel = channels.channel(for: id)
        channel.queue.async { completion(self.performWrite(level, id, on: channel)) }
    }

    private func run<Result: Sendable>(on id: DisplayID, _ work: @escaping @Sendable (DisplayChannel) -> Result) async -> Result {
        let channel = channels.channel(for: id)
        return await withCheckedContinuation { continuation in
            channel.queue.async { continuation.resume(returning: work(channel)) }
        }
    }

    private func performProbe(_ id: DisplayID, on channel: DisplayChannel) -> DDCProbeResult {
        channel.transport = provider.transport(for: id)
        guard let transport = channel.transport else { return .unsupported }
        for _ in 0..<Self.probeAttempts {
            guard let reply = requestLuminance(from: transport), reply.maximum > 0 else { continue }
            channel.maximum = reply.maximum
            return .supported(maximum: reply.maximum, current: reply.current)
        }
        return .unsupported
    }

    private func requestLuminance(from transport: DDCTransport) -> (current: UInt16, maximum: UInt16)? {
        guard transport.write(DDCPacket.getVCP(Self.luminanceCode)) else { return nil }
        sleep(Self.replyDelay)
        guard let bytes = transport.read(count: Self.replyLength) else { return nil }
        return DDCPacket.parseVCPReply(bytes, code: Self.luminanceCode)
    }

    private func performWrite(_ level: BrightnessLevel, _ id: DisplayID, on channel: DisplayChannel) -> Bool {
        if channel.transport == nil { channel.transport = provider.transport(for: id) }
        guard let transport = channel.transport else { return false }
        let value = UInt16((level.value * Double(channel.maximum)).rounded())
        let packet = DDCPacket.setVCP(Self.luminanceCode, value: value)
        if transport.write(packet) { return true }
        sleep(Self.retryDelay)
        if transport.write(packet) { return true }
        channel.transport = nil
        return false
    }
}
