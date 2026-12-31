import SwiftUI

@main
struct ScreenControlApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra("Display Control Center", systemImage: "display.2") {
            DisplayPanelView(
                model: AppComposition.shared.model,
                openWindow: { AppComposition.shared.mainWindow.show() })
        }
        .menuBarExtraStyle(.window)
    }
}
