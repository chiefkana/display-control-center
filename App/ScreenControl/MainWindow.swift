import AppKit
import DisplayPowerApp
import SwiftUI

@MainActor
final class MainWindow {
    private let window = NSWindow()

    init(model: DisplayPanelModel) {
        let panel = DisplayPanelView(model: model, openWindow: { [weak self] in self?.show() })
        window.contentViewController = NSHostingController(rootView: panel)
        window.title = "Display Control Center"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
    }

    func show() {
        window.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate()
    }
}
