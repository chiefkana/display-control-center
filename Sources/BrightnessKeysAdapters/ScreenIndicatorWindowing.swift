import AppKit
import DisplayKernel
import SwiftUI

private final class IndicatorPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
public final class ScreenIndicatorWindowing: IndicatorWindowing {
    private static let size = CGSize(width: 260, height: 90)

    private let frames: DisplayFrameLookup
    private var panels: [DisplayID: NSPanel] = [:]

    public init(frames: DisplayFrameLookup) {
        self.frames = frames
    }

    public func show(_ content: IndicatorContent, on id: DisplayID) {
        guard let frame = IndicatorTarget.frame(for: id, size: Self.size, lookup: frames) else {
            hide(on: id)
            return
        }
        let panel = panels[id] ?? makePanel()
        panels[id] = panel
        (panel.contentView as? NSHostingView<IndicatorView>)?.rootView = IndicatorView(content: content)
        panel.setFrame(frame, display: true)
        panel.orderFrontRegardless()
    }

    public func hide(on id: DisplayID) {
        guard let panel = panels.removeValue(forKey: id) else { return }
        panel.orderOut(nil)
        panel.close()
    }

    private func makePanel() -> NSPanel {
        let panel = IndicatorPanel(
            contentRect: CGRect(origin: .zero, size: Self.size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.level = .screenSaver
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isReleasedWhenClosed = false
        panel.contentView = NSHostingView(rootView: IndicatorView(content: IndicatorContent(level: .full, mode: .hardware)))
        return panel
    }
}
