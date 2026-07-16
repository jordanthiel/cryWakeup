import SwiftUI

struct SettingsView: View {
    @ObservedObject var monitor: AudioMonitor
    @Environment(\.dismiss) private var dismiss
    @State private var testSent = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Sensitivity") {
                    VStack(alignment: .leading) {
                        Text("Trigger threshold: \(Int(monitor.thresholdDB)) dB")
                        Slider(value: $monitor.thresholdDB, in: -60...0, step: 1)
                    }
                    VStack(alignment: .leading) {
                        Text("Sustained duration: \(monitor.sustainedSeconds, specifier: "%.1f")s")
                        Slider(value: $monitor.sustainedSeconds, in: 0.5...10, step: 0.5)
                    }
                    VStack(alignment: .leading) {
                        Text("Re-alert interval: \(Int(monitor.realertSeconds))s")
                        Slider(value: $monitor.realertSeconds, in: 15...300, step: 15)
                    }
                }

                Section("Alerts") {
                    Button("Send Test Alert") {
                        NotificationManager.shared.sendTestAlert()
                        testSent = true
                    }
                    if testSent {
                        Text("Test alert sent — check your Lock Screen and Apple Watch.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Text("Lower dB thresholds and shorter sustained durations make CryWakeup more sensitive, but more likely to trigger on non-crying noise.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    SettingsView(monitor: AudioMonitor())
}
