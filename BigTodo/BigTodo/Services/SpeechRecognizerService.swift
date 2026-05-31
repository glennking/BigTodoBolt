import Foundation
import Speech
import AVFoundation
import Combine

enum SpeechRecognizerState {
    case idle
    case requestingPermission
    case transcribing
    case completed
    case error(Error)
}

enum SpeechRecognizerError: LocalizedError {
    case permissionDenied
    case notAvailable
    case recognitionFailed(Error)

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Speech recognition permission was denied."
        case .notAvailable:
            return "Speech recognition is not available on this device."
        case .recognitionFailed(let err):
            return "Recognition failed: \(err.localizedDescription)"
        }
    }
}

struct TranscriptionResult {
    let text: String
    let confidence: Double
    let segments: [TranscriptionSegment]
}

struct TranscriptionSegment {
    let text: String
    let timestampStart: Double
    let timestampEnd: Double
    let confidence: Double
}

@MainActor
final class SpeechRecognizerService: ObservableObject {
    @Published var state: SpeechRecognizerState = .idle
    @Published var liveTranscript: String = ""

    private let recognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var audioEngine: AVAudioEngine?

    let transcriptionPublisher = PassthroughSubject<TranscriptionResult, Never>()

    init() {
        recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    }

    func requestPermissions() async {
        let status = SFSpeechRecognizer.authorizationStatus()
        guard status == .notDetermined else { return }
        state = .requestingPermission
        let result = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        state = result == .authorized ? .idle : .error(SpeechRecognizerError.permissionDenied)
    }

    func transcribeFile(at url: URL) async throws -> TranscriptionResult {
        guard SFSpeechRecognizer.authorizationStatus() == .authorized else {
            throw SpeechRecognizerError.permissionDenied
        }
        guard let recognizer, recognizer.isAvailable else {
            throw SpeechRecognizerError.notAvailable
        }

        state = .transcribing

        return try await withCheckedThrowingContinuation { continuation in
            let request = SFSpeechURLRecognitionRequest(url: url)
            request.shouldReportPartialResults = false
            request.taskHint = .dictation
            request.addsPunctuation = true

            recognizer.recognitionTask(with: request) { [weak self] result, error in
                if let error {
                    Task { @MainActor [weak self] in
                        self?.state = .error(SpeechRecognizerError.recognitionFailed(error))
                    }
                    continuation.resume(throwing: SpeechRecognizerError.recognitionFailed(error))
                    return
                }

                guard let result, result.isFinal else { return }

                let segments = result.bestTranscription.segments.map { seg in
                    TranscriptionSegment(
                        text: seg.substring,
                        timestampStart: seg.timestamp,
                        timestampEnd: seg.timestamp + seg.duration,
                        confidence: Double(seg.confidence)
                    )
                }

                let transcriptionResult = TranscriptionResult(
                    text: result.bestTranscription.formattedString,
                    confidence: Double(result.bestTranscription.segments.map { $0.confidence }.reduce(0, +)) / Double(max(1, result.bestTranscription.segments.count)),
                    segments: segments
                )

                Task { @MainActor [weak self] in
                    self?.state = .completed
                    self?.transcriptionPublisher.send(transcriptionResult)
                }

                continuation.resume(returning: transcriptionResult)
            }
        }
    }

    func startLiveTranscription() throws {
        guard SFSpeechRecognizer.authorizationStatus() == .authorized else {
            throw SpeechRecognizerError.permissionDenied
        }
        guard let recognizer, recognizer.isAvailable else {
            throw SpeechRecognizerError.notAvailable
        }

        stopLiveTranscription()

        let engine = AVAudioEngine()
        audioEngine = engine

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        recognitionRequest = request

        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
        }

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor [weak self] in
                if let result {
                    self?.liveTranscript = result.bestTranscription.formattedString
                }
                if error != nil || result?.isFinal == true {
                    self?.stopLiveTranscription()
                }
            }
        }

        engine.prepare()
        try engine.start()
        state = .transcribing
    }

    func stopLiveTranscription() {
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        audioEngine = nil
        recognitionRequest = nil
        recognitionTask = nil
        state = .idle
    }
}
