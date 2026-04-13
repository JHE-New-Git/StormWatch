import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var manager: PressureManager
    @State private var showClearConfirm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {

                Toggle(isOn: Binding(
                    get: { manager.isMonitoring },
                    set: { on in
                        if on { manager.startMonitoring() }
                        else  { manager.stopMonitoring()  }
                    }
                )) {
                    Label("Monitor", systemImage: "waveform.path.ecg")
                        .font(.system(size: 13))
                }
                .padding(.top, 6)

                Divider()

                infoRow(label: "Readings", value: "\(manager.readings.count)")
                infoRow(label: "Altitude",  value: String(format: "%.0f m", manager.altitude))
                infoRow(label: "Interval",  value: "60 sec")

                Divider()

                VStack(alignment: .leading, spacing: 4) {
                    Text("Beaufort Rules")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.secondary)
                    thresholdRow(color: .yellow, label: "Breeze",
                                 value: "≥2 mb/hr",  detail: "Force 6+")
                    thresholdRow(color: .orange, label: "Gale",
                                 value: "≥3.5 mb/3hr", detail: "Force 8")
                    thresholdRow(color: .red,    label: "Storm",
                                 value: "≥6 mb/3hr",  detail: "Force 10")
                }
                .padding(.vertical, 4)

                Divider()

                Button(role: .destructive) {
                    showClearConfirm = true
                } label: {
                    Label("Clear History", systemImage: "trash")
                        .font(.system(size: 13))
                }
                .confirmationDialog(
                    "Clear all pressure history?",
                    isPresented: $showClearConfirm,
                    titleVisibility: .visible
                ) {
                    Button("Clear", role: .destructive) {
                        manager.clearHistory()
                    }
                }
            }
            .padding(.horizontal, 8)
        }
        .navigationTitle("Settings")
    }

    private func infoRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .medium))
        }
    }

    private func thresholdRow(color: Color, label: String,
                               value: String, detail: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(label)
                .font(.system(size: 11))
            Spacer()
            VStack(alignment: .trailing, spacing: 0) {
                Text(value)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(color)
                Text(detail)
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
            }
        }
    }
}
