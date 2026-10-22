import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        AppComposition.shared.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        AppComposition.shared.model.quit()
    }
}
