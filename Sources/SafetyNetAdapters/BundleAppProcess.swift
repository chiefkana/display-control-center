import AppKit
import Foundation
import SafetyNet

@MainActor
public final class BundleAppProcess: AppProcess {
    private let bundleIdentifier: String
    private let runningPIDs: (String) -> [pid_t]

    public init(
        bundleIdentifier: String,
        runningPIDs: @escaping (String) -> [pid_t] = { identifier in
            NSRunningApplication.runningApplications(withBundleIdentifier: identifier).map(\.processIdentifier)
        }
    ) {
        self.bundleIdentifier = bundleIdentifier
        self.runningPIDs = runningPIDs
    }

    public var isRunning: Bool { runningPID != nil }

    public var runningPID: pid_t? { runningPIDs(bundleIdentifier).first }
}
