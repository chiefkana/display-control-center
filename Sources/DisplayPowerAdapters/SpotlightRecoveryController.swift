import CoreGraphics
import Darwin

public struct SpotlightWindow: Sendable, Equatable {
    public let pid: pid_t
    public let layer: Int
    public let bounds: CGRect

    public init(pid: pid_t, layer: Int, bounds: CGRect) {
        self.pid = pid
        self.layer = layer
        self.bounds = bounds
    }
}

@MainActor
public protocol SpotlightSystemDriver {
    func spotlightHostPIDs() -> [pid_t]
    func activeDisplayBounds() -> [CGRect]
    func windows(for pids: Set<pid_t>) -> [SpotlightWindow]
    func clearSavedPosition()
    func terminate(_ pid: pid_t)
}

@MainActor
public final class SpotlightRecoveryController {
    private static let minimumWindowWidth: CGFloat = 100
    private static let minimumWindowHeight: CGFloat = 20

    private let driver: SpotlightSystemDriver

    public init(driver: SpotlightSystemDriver) {
        self.driver = driver
    }

    public convenience init() {
        self.init(driver: SystemSpotlightDriver())
    }

    public func recoverIfOffScreen() {
        let pids = driver.spotlightHostPIDs()
        let activeBounds = driver.activeDisplayBounds()
        guard !pids.isEmpty, !activeBounds.isEmpty else { return }

        let stranded = strandedPIDs(
            from: driver.windows(for: Set(pids)),
            activeBounds: activeBounds
        )
        guard !stranded.isEmpty else { return }

        driver.clearSavedPosition()
        stranded.forEach(driver.terminate)
    }

    private func strandedPIDs(from windows: [SpotlightWindow], activeBounds: [CGRect]) -> [pid_t] {
        var seen: Set<pid_t> = []
        var result: [pid_t] = []
        for window in windows where isStrandedFloatingWindow(window, activeBounds: activeBounds) {
            if seen.insert(window.pid).inserted {
                result.append(window.pid)
            }
        }
        return result
    }

    private func isStrandedFloatingWindow(_ window: SpotlightWindow, activeBounds: [CGRect]) -> Bool {
        guard window.layer > 0,
              window.bounds.width >= Self.minimumWindowWidth,
              window.bounds.height >= Self.minimumWindowHeight else {
            return false
        }
        return !activeBounds.contains { $0.intersects(window.bounds) }
    }
}
