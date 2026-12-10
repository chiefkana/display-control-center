import Brightness
import DisplayKernel
import Foundation

@MainActor
public final class DDCBrightness: HardwareBrightness {
    private let worker: DDCWorker
    private let onWriteFailure: @MainActor (DisplayID, BrightnessError) -> Void
    private var results: [DisplayID: DDCProbeResult] = [:]
    private var levels: [DisplayID: BrightnessLevel] = [:]

    public convenience init(onWriteFailure: @escaping @MainActor (DisplayID, BrightnessError) -> Void) {
        let worker = DDCWorker(provider: IOAVServiceDDCTransportProvider(), sleep: { Thread.sleep(forTimeInterval: $0.seconds) })
        self.init(worker: worker, onWriteFailure: onWriteFailure)
    }

    init(worker: DDCWorker, onWriteFailure: @escaping @MainActor (DisplayID, BrightnessError) -> Void) {
        self.worker = worker
        self.onWriteFailure = onWriteFailure
    }

    public func isControllable(_ id: DisplayID) -> Bool { levels[id] != nil }

    public func level(of id: DisplayID) -> BrightnessLevel? { levels[id] }

    public func set(_ level: BrightnessLevel, for id: DisplayID) throws {
        guard levels[id] != nil else { throw BrightnessError.notControllable }
        levels[id] = level
        let onWriteFailure = onWriteFailure
        worker.enqueueWrite(level: level, for: id) { succeeded in
            guard !succeeded else { return }
            Task { @MainActor in onWriteFailure(id, .ddcWriteFailed) }
        }
    }

    public func probeResult(for id: DisplayID) -> DDCProbeResult? { results[id] }

    public func probe(_ ids: [DisplayID]) async {
        for id in ids {
            let result = await worker.probe(id)
            results[id] = result
            levels[id] = Self.level(from: result)
        }
    }

    private static func level(from result: DDCProbeResult) -> BrightnessLevel? {
        guard case let .supported(maximum, current) = result else { return nil }
        return BrightnessLevel(Double(current) / Double(maximum))
    }
}

private extension Duration {
    var seconds: Double {
        Double(components.seconds) + Double(components.attoseconds) / 1e18
    }
}
