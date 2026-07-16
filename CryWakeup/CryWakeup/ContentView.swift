import SwiftUI

struct ContentView: View {
    @StateObject private var monitor = AudioMonitor()
    @State private var showingSettings = false

    private static let timeFormatter: DateComponentsFormatter = {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute, .second]
        formatter.unitsStyle = .abbreviated
        return formatter
    }()

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                statusHeader
                levelMeter

                if let start = monitor.listeningStartDate {
                    TimelineView(.periodic(from: start, by: 1)) { context in
                        Text("Listening for \(Self.timeFormatter.string(from: start, to: context.date) ?? "--")")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Button {
                    monitor.isListening ? monitor.stop() : monitor.start()
                } label: {
                    Text(monitor.isListening ? "Stop Listening" : "Start Listening")
                        .font(.title2.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(monitor.isListening ? .red : .green)

                if let error = monitor.errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.footnote)
                }

                if !monitor.eventLog.isEmpty {
                    recentAlerts
                }

                Spacer()

                Text("⚠️ Background this app (Home button / swipe up) instead of force-quitting it, and keep your phone charged overnight — iOS stops listening for good if the app is force-quit.")
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            }
            .padding()
            .navigationTitle("CryWakeup")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView(monitor: monitor)
            }
        }
    }

    private var statusHeader: some View {
        Label(
            monitor.isListening ? "Listening" : "Idle",
            systemImage: monitor.isListening ? "waveform.circle.fill" : "waveform.circle"
        )
        .font(.title)
        .foregroundStyle(monitor.isListening ? .green : .secondary)
    }

    private var levelMeter: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Mic level: \(Int(monitor.currentLevelDB)) dB")
                .font(.caption)
                .foregroundStyle(.secondary)
            GeometryReader { geo in
                let normalized = normalizedLevel(monitor.currentLevelDB)
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6).fill(.gray.opacity(0.2))
                    RoundedRectangle(cornerRadius: 6)
                        .fill(normalized > thresholdNormalized ? .red : .green)
                        .frame(width: geo.size.width * CGFloat(normalized))
                }
            }
            .frame(height: 16)
        }
    }

    private var thresholdNormalized: Float {
        normalizedLevel(Float(monitor.thresholdDB))
    }

    private func normalizedLevel(_ db: Float) -> Float {
        let minDB: Float = -60
        let maxDB: Float = 0
        return min(max((db - minDB) / (maxDB - minDB), 0), 1)
    }

    private var recentAlerts: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Recent alerts").font(.headline)
            ForEach(monitor.eventLog.prefix(5), id: \.self) { date in
                Text(date.formatted(date: .omitted, time: .standard))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    ContentView()
}
