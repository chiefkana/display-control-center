import DisplayPowerApp
import SwiftUI

struct DisplayRowView: View {
    let row: DisplayRow
    let onToggle: () -> Void
    let onBrightness: (Double) -> Void

    private var isEnabled: Bool { row.state == .enabled }

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                VStack(alignment: .leading) {
                    Text(row.name).font(.headline)
                    Text("\(tagLabel) · \(row.resolution.width) x \(row.resolution.height) · \(stateLabel)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .opacity(isEnabled ? 1 : 0.5)
                Spacer()
                control
            }
            brightnessSlider
            if row.isSoftwareDimmed {
                Text("Software dimming").font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    private var brightnessSlider: some View {
        Slider(value: Binding(get: { row.brightness }, set: { onBrightness($0) }), in: 0...1) {
            Text("Brightness")
        }
        .labelsHidden()
        .disabled(row.isBrightnessLocked)
        .opacity(row.isBrightnessLocked ? 0.5 : 1)
    }

    @ViewBuilder private var control: some View {
        if isEnabled {
            Toggle("Enabled", isOn: Binding(get: { true }, set: { _ in onToggle() }))
                .labelsHidden()
                .disabled(row.isToggleLocked)
        } else {
            Button("Enable", action: onToggle)
        }
    }

    private var tagLabel: String { row.tag == .main ? "Main" : "External" }
    private var stateLabel: String { isEnabled ? "Enabled" : "Disabled" }
}
