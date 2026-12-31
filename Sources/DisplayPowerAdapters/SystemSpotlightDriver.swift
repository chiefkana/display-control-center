import AppKit
import CoreFoundation
import CoreGraphics
import Darwin

@MainActor
struct SystemSpotlightDriver: SpotlightSystemDriver {
    private static let hostBundleIdentifiers = ["com.apple.campo", "com.apple.Spotlight"]
    private static let spotlightDomain = "com.apple.Spotlight"
    private static let stickyPositionKeys = [
        "userHasMovedWindow",
        "lastWindowPosition",
        "lastVisibleScreenRect",
    ]

    func spotlightHostPIDs() -> [pid_t] {
        Self.hostBundleIdentifiers.flatMap {
            NSRunningApplication.runningApplications(withBundleIdentifier: $0)
                .map(\.processIdentifier)
                .filter { $0 > 0 }
        }
    }

    func activeDisplayBounds() -> [CGRect] {
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetActiveDisplayList(count, &ids, &count) == .success else { return [] }
        return ids.prefix(Int(count)).map(CGDisplayBounds)
    }

    func windows(for pids: Set<pid_t>) -> [SpotlightWindow] {
        guard !pids.isEmpty,
              let raw = CGWindowListCopyWindowInfo(.optionAll, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        return raw.compactMap { parseWindow($0, matching: pids) }
    }

    func clearSavedPosition() {
        let domain = Self.spotlightDomain as CFString
        for key in Self.stickyPositionKeys {
            CFPreferencesSetAppValue(key as CFString, nil, domain)
        }
        CFPreferencesAppSynchronize(domain)
    }

    func terminate(_ pid: pid_t) {
        guard pid > 0 else { return }
        _ = Darwin.kill(pid, SIGTERM)
    }

    private func parseWindow(_ info: [String: Any], matching pids: Set<pid_t>) -> SpotlightWindow? {
        guard let pidNumber = info[kCGWindowOwnerPID as String] as? NSNumber else { return nil }
        let pid = pidNumber.int32Value
        guard pids.contains(pid),
              let layer = (info[kCGWindowLayer as String] as? NSNumber)?.intValue,
              let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
              let bounds = CGRect(dictionaryRepresentation: boundsDict) else {
            return nil
        }
        return SpotlightWindow(pid: pid, layer: layer, bounds: bounds)
    }
}
