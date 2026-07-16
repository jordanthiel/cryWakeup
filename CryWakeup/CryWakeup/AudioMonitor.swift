import AVFoundation
import SwiftUI

/// Keeps the microphone listening (including in the background) and raises a
/// "cry event" whenever the input level stays above a threshold for a
/// sustained duration.
final class AudioMonitor: ObservableObject {
    @Published var isListening = false
    @Published var currentLevelDB: Float = -80
    @Published var listeningStartDate: Date?
    @Published var lastEventDate: Date?
    @Published var eventLog: [Date] = []
    @Published var errorMessage: String?

    @AppStorage("thresholdDB") var thresholdDB: Double = -25
    @AppStorage("sustainedSeconds") var sustainedSeconds: Double = 2.0
    @AppStorage("realertSeconds") var realertSeconds: Double = 60.0

    private let engine = AVAudioEngine()
    private var silentPlayerNode: AVAudioPlayerNode?
    private var aboveThresholdSince: Date?

    func start() {
        guard !isListening else { return }
        do {
            try configureSession()
            try startEngine()
            isListening = true
            listeningStartDate = Date()
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't start listening: \(error.localizedDescription)"
            stop()
        }
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        silentPlayerNode?.stop()
        engine.stop()
        isListening = false
        listeningStartDate = nil
        aboveThresholdSince = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func configureSession() throws {
        let session = AVAudioSession.sharedInstance()
        // .playAndRecord (rather than plain .record) plus the silent output loop
        // below is what makes iOS treat this as an active "audio" app for the
        // UIBackgroundModes=audio background execution grant.
        try session.setCategory(
            .playAndRecord,
            mode: .measurement,
            options: [.mixWithOthers, .allowBluetooth, .defaultToSpeaker]
        )
        try session.setActive(true, options: [])
    }

    private func startEngine() throws {
        let input = engine.inputNode
        let format = input.inputFormat(forBus: 0)

        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buffer, _ in
            self?.process(buffer: buffer)
        }

        let player = AVAudioPlayerNode()
        engine.attach(player)
        let outputFormat = engine.outputNode.inputFormat(forBus: 0)
        engine.connect(player, to: engine.mainMixerNode, format: outputFormat)
        silentPlayerNode = player

        engine.prepare()
        try engine.start()

        scheduleSilentLoop(on: player, format: outputFormat)
    }

    /// Loops an inaudible (all-zero) buffer out the output node. A pure-record
    /// session with no output is suspended more aggressively by iOS in the
    /// background than one that's also actively "playing" — this keeps the
    /// render graph alive without producing any actual sound.
    private func scheduleSilentLoop(on player: AVAudioPlayerNode, format: AVAudioFormat) {
        let frameCount = AVAudioFrameCount(format.sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount
        player.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
        player.play()
    }

    private func process(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData else { return }
        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else { return }
        let samples = channelData[0]

        var sum: Float = 0
        for i in 0..<frameLength {
            let sample = samples[i]
            sum += sample * sample
        }
        let rms = sqrt(sum / Float(frameLength))
        let db = 20 * log10(max(rms, 1e-9))

        DispatchQueue.main.async { [weak self] in
            self?.currentLevelDB = db
            self?.evaluateThreshold(db: db)
        }
    }

    private func evaluateThreshold(db: Float) {
        let now = Date()
        guard db >= Float(thresholdDB) else {
            aboveThresholdSince = nil
            return
        }
        if let since = aboveThresholdSince {
            if now.timeIntervalSince(since) >= sustainedSeconds {
                fireEventIfNeeded(now: now)
            }
        } else {
            aboveThresholdSince = now
        }
    }

    private func fireEventIfNeeded(now: Date) {
        if let last = lastEventDate, now.timeIntervalSince(last) < realertSeconds {
            return
        }
        lastEventDate = now
        eventLog.insert(now, at: 0)
        if eventLog.count > 50 { eventLog.removeLast() }
        NotificationManager.shared.sendCryAlert()
    }
}
