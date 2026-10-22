import DisplayPowerApp
import SwiftUI

struct DisplayRowView: View {
    let row: DisplayRow
    let onToggle: () -> Void

    private var isEnabled: Bool { row.state == .enabled }

    var body: some View {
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
