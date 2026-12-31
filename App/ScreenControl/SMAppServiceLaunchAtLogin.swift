import DisplayPowerApp
import Foundation
import ServiceManagement

private struct LoginItemNotApproved: LocalizedError {
    var errorDescription: String? {
        "Approve Display Control Center in System Settings > General > Login Items"
    }
}

@MainActor
struct SMAppServiceLaunchAtLogin: LaunchAtLogin {
    var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
            if !isEnabled { throw LoginItemNotApproved() }
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
