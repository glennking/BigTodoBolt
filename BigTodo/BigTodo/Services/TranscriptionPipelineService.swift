import Foundation
import SwiftData
import Combine

@MainActor
final class TranscriptionPipelineService: ObservableObject {
    @Published var isProcessing: Bool = false
    @Published var processingQueueCount: Int = 0

    private let speechService: SpeechRecognizerService
    private let extractor = TodoExtractorService()
    private let modelContext: ModelContext
    private var cancellables = Set<AnyCancellable>()
    private var processingQueue: [URL] = []

    init(speechService: SpeechRecognizerService, modelContext: ModelContext) {
        self.speechService = speechService
        self.modelContext = modelContext
        observeNewSessions()
    }

    private func observeNewSessions() {
        NotificationCenter.default.publisher(for: .newAudioSessionReady)
            .compactMap { $0.object as? URL }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] url in
                self?.enqueue(audioFileURL: url)
            }
            .store(in: &cancellables)
    }

    func enqueue(audioFileURL: URL) {
        processingQueue.append(audioFileURL)
        processingQueueCount = processingQueue.count
        processNextIfIdle()
    }

    private func processNextIfIdle() {
        guard !isProcessing, !processingQueue.isEmpty else { return }
        let url = processingQueue.removeFirst()
        processingQueueCount = processingQueue.count
        Task {
            await processAudioFile(at: url)
            processNextIfIdle()
        }
    }

    private func processAudioFile(at url: URL) async {
        isProcessing = true
        defer { isProcessing = false }

        let sessionEntity = AudioSession(
            fileURL: url.absoluteString,
            durationSeconds: 0
        )
        modelContext.insert(sessionEntity)

        do {
            let result = try await speechService.transcribeFile(at: url)

            let transcription = Transcription(
                text: result.text,
                confidence: result.confidence,
                timestampStart: result.segments.first?.timestampStart ?? 0,
                timestampEnd: result.segments.last?.timestampEnd ?? 0
            )
            transcription.audioSession = sessionEntity
            modelContext.insert(transcription)

            let extractedTodos = extractor.extract(from: result.text)
            for extracted in extractedTodos {
                let todo = TodoItem(
                    title: extracted.title,
                    priority: extracted.priority,
                    sourceTranscriptionID: transcription.id
                )
                todo.transcription = transcription
                transcription.extractedTodos.append(todo)
                modelContext.insert(todo)
            }

            transcription.extractedTodoCount = extractedTodos.count
            sessionEntity.isProcessed = true

            try modelContext.save()
        } catch {
            print("TranscriptionPipeline error: \(error)")
        }
    }
}

extension Notification.Name {
    static let newAudioSessionReady = Notification.Name("newAudioSessionReady")
}
