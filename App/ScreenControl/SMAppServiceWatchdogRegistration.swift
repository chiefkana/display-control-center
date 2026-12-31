import DisplayPowerApp
import Foundation
import ServiceManagement

private struct WatchdogNotApproved: LocalizedError {
    var errorDescription: String? {
        "Approve the Display Control Center watchdog in System Settings > General > Login Items"
    }
}

@MainActor
struct SMAppServiceWatchdogRegistration: WatchdogRegistration {
    private let service = SMAppService.agent(plistName: "com.kaspi.ScreenControl.watchdog.plist")

    var isRegistered: Bool { service.status == .enabled }

    func register() throws {
        try service.register()
        if !isRegistered { throw WatchdogNotApproved() }
    }
}
