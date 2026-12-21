import AppKit
import DisplayPowerApp
import SwiftUI

struct DisplayPanelView: View {
    let model: DisplayPanelModel
    let openWindow: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(model.rows) { row in
                DisplayRowView(
                    row: row,
                    onToggle: { model.toggle(row.id) },
                    onBrightness: { model.setBrightness($0, for: row.id) })
            }
            if let message = model.errorMessage {
                Text(message).foregroundStyle(.red)
            }
            if let message = model.brightnessMessage {
                Text(message).foregroundStyle(.red)
            }
            if let message = model.watchdogMessage {
                Text(message).foregroundStyle(.red)
            }
            if let message = model.brightnessKeysMessage {
                Text(message).foregroundStyle(.red)
            }
            Divider()
            Toggle(
                "Launch at login",
                isOn: Binding(get: { model.isLaunchAtLoginEnabled }, set: { model.setLaunchAtLogin($0) }))
            .id(model.launchAtLoginRevision)
            HStack {
                Button("Open Window", action: openWindow)
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
            }
        }
        .padding()
        .frame(minWidth: 320)
        .onAppear {
            model.refresh()
            model.refreshBrightnessKeys()
        }
    }
}
