import Foundation
import AVFoundation
import Combine

enum AudioRecorderState {
    case idle
    case requestingPermission
    case recording
    case paused
    case stopped
    case error(Error)
}

enum AudioRecorderError: LocalizedError {
    case permissionDenied
    case sessionSetupFailed(Error)
    case recordingFailed(Error)
    case fileCreationFailed

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Microphone permission was denied."
        case .sessionSetupFailed(let err):
            return "Audio session setup failed: \(err.localizedDescription)"
        case .recordingFailed(let err):
            return "Recording failed: \(err.localizedDescription)"
        case .fileCreationFailed:
            return "Failed to create audio file."
        }
    }
}

@MainActor
final class AudioRecorderService: NSObject, ObservableObject {
    @Published var state: AudioRecorderState = .idle
    @Published var currentSessionURL: URL?
    @Published var currentLevelDecibels: Float = -160
    @Published var elapsedSeconds: Double = 0

    private var audioRecorder: AVAudioRecorder?
    private var levelTimer: Timer?
    private var elapsedTimer: Timer?
    private var sessionStartDate: Date?

    let newSessionPublisher = PassthroughSubject<URL, Never>()

    private static let chunkDurationSeconds: TimeInterval = 30

    var isRecording: Bool {
        if case .recording = state { return true }
        return false
    }

    func requestPermissions() async {
        guard AVAudioApplication.shared.recordPermission == .undetermined else { return }
        state = .requestingPermission
        let granted = await AVAudioApplication.requestRecordPermission()
        state = granted ? .idle : .error(AudioRecorderError.permissionDenied)
    }

    func startRecording() {
        guard AVAudioApplication.shared.recordPermission == .granted else {
            state = .error(AudioRecorderError.permissionDenied)
            return
        }
        guard !isRecording else { return }

        do {
            let url = makeNewAudioFileURL()
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 16000,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue,
                AVEncoderBitRateKey: 32000
            ]

            audioRecorder = try AVAudioRecorder(url: url, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.isMeteringEnabled = true
            audioRecorder?.record()

            currentSessionURL = url
            sessionStartDate = Date()
            state = .recording

            startLevelMonitor()
            startElapsedTimer()
        } catch {
            state = .error(AudioRecorderError.sessionSetupFailed(error))
        }
    }

    func stopRecording() {
        audioRecorder?.stop()
        stopTimers()
        if let url = currentSessionURL {
            newSessionPublisher.send(url)
        }
        state = .stopped
        currentSessionURL = nil
        sessionStartDate = nil
        elapsedSeconds = 0
    }

    func pauseRecording() {
        guard isRecording else { return }
        audioRecorder?.pause()
        stopTimers()
        state = .paused
    }

    func resumeRecording() {
        guard case .paused = state else { return }
        audioRecorder?.record()
        state = .recording
        startLevelMonitor()
        startElapsedTimer()
    }

    func handleAppEnteringBackground() {
        guard isRecording else { return }
    }

    private func makeNewAudioFileURL() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let recordings = docs.appendingPathComponent("Recordings", isDirectory: true)
        try? FileManager.default.createDirectory(at: recordings, withIntermediateDirectories: true)
        let filename = "session_\(ISO8601DateFormatter().string(from: Date())).m4a"
        return recordings.appendingPathComponent(filename)
    }

    private func startLevelMonitor() {
        levelTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.audioRecorder?.updateMeters()
                self?.currentLevelDecibels = self?.audioRecorder?.averagePower(forChannel: 0) ?? -160
            }
        }
    }

    private func startElapsedTimer() {
        elapsedTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let start = self?.sessionStartDate else { return }
                self?.elapsedSeconds = Date().timeIntervalSince(start)
            }
        }
    }

    private func stopTimers() {
        levelTimer?.invalidate()
        levelTimer = nil
        elapsedTimer?.invalidate()
        elapsedTimer = nil
    }
}

extension AudioRecorderService: AVAudioRecorderDelegate {
    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        Task { @MainActor in
            if !flag {
                self.state = .error(AudioRecorderError.recordingFailed(
                    NSError(domain: "AudioRecorder", code: -1, userInfo: [NSLocalizedDescriptionKey: "Recording finished unsuccessfully"])
                ))
            }
        }
    }

    nonisolated func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        Task { @MainActor in
            if let error {
                self.state = .error(AudioRecorderError.recordingFailed(error))
            }
        }
    }
}
