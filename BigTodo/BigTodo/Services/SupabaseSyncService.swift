import Foundation
import SwiftData
import Combine

struct SupabaseConfig {
    static let url = "https://0ec90b57d6e95fcbda19832f.supabase.co"
    static let anonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJib2x0IiwicmVmIjoiMGVjOTBiNTdkNmU5NWZjYmRhMTk4MzJmIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTg4ODE1NzQsImV4cCI6MTc1ODg4MTU3NH0.9I8-U0x86Ak8t2DGaIk0HfvTSLsAyzdnz-Nw00mMkKw"
}

struct SupabaseTodoPayload: Codable {
    let id: String
    let title: String
    let notes: String
    let is_completed: Bool
    let priority: String
    let created_at: String
    let completed_at: String?
    let due_date: String?
    let source_transcription_id: String?
}

struct SupabaseTranscriptionPayload: Codable {
    let id: String
    let text: String
    let confidence: Double
    let timestamp_start: Double
    let timestamp_end: Double
    let created_at: String
    let extracted_todo_count: Int
    let audio_session_id: String?
}

struct SupabaseAudioSessionPayload: Codable {
    let id: String
    let started_at: String
    let ended_at: String?
    let file_url: String
    let duration_seconds: Double
    let is_processed: Bool
}

@MainActor
final class SupabaseSyncService: ObservableObject {
    @Published var isSyncing: Bool = false
    @Published var lastSyncDate: Date?
    @Published var syncError: String?

    private let modelContext: ModelContext
    private let session: URLSession

    private var baseURL: URL {
        URL(string: SupabaseConfig.url)!
    }

    private var defaultHeaders: [String: String] {
        [
            "apikey": SupabaseConfig.anonKey,
            "Authorization": "Bearer \(SupabaseConfig.anonKey)",
            "Content-Type": "application/json",
            "Prefer": "return=representation"
        ]
    }

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.session = URLSession.shared
    }

    func syncAll() async {
        guard !isSyncing else { return }
        isSyncing = true
        syncError = nil
        defer { isSyncing = false }

        do {
            try await syncAudioSessions()
            try await syncTranscriptions()
            try await syncTodos()
            lastSyncDate = Date()
            try modelContext.save()
        } catch {
            syncError = error.localizedDescription
            print("Sync error: \(error)")
        }
    }

    private func syncAudioSessions() async throws {
        let descriptor = FetchDescriptor<AudioSession>(
            predicate: #Predicate { !$0.isSynced }
        )
        let sessions = try modelContext.fetch(descriptor)
        guard !sessions.isEmpty else { return }

        let isoFormatter = ISO8601DateFormatter()
        let payloads = sessions.map { s in
            SupabaseAudioSessionPayload(
                id: s.id.uuidString,
                started_at: isoFormatter.string(from: s.startedAt),
                ended_at: s.endedAt.map { isoFormatter.string(from: $0) },
                file_url: s.fileURL,
                duration_seconds: s.durationSeconds,
                is_processed: s.isProcessed
            )
        }

        try await upsert(table: "audio_sessions", payloads: payloads)
        sessions.forEach { $0.isSynced = true }
    }

    private func syncTranscriptions() async throws {
        let descriptor = FetchDescriptor<Transcription>(
            predicate: #Predicate { !$0.isSynced }
        )
        let transcriptions = try modelContext.fetch(descriptor)
        guard !transcriptions.isEmpty else { return }

        let isoFormatter = ISO8601DateFormatter()
        let payloads = transcriptions.map { t in
            SupabaseTranscriptionPayload(
                id: t.id.uuidString,
                text: t.text,
                confidence: t.confidence,
                timestamp_start: t.timestampStart,
                timestamp_end: t.timestampEnd,
                created_at: isoFormatter.string(from: t.createdAt),
                extracted_todo_count: t.extractedTodoCount,
                audio_session_id: t.audioSession?.id.uuidString
            )
        }

        try await upsert(table: "transcriptions", payloads: payloads)
        transcriptions.forEach { $0.isSynced = true }
    }

    private func syncTodos() async throws {
        let descriptor = FetchDescriptor<TodoItem>(
            predicate: #Predicate { !$0.isSynced }
        )
        let todos = try modelContext.fetch(descriptor)
        guard !todos.isEmpty else { return }

        let isoFormatter = ISO8601DateFormatter()
        let payloads = todos.map { t in
            SupabaseTodoPayload(
                id: t.id.uuidString,
                title: t.title,
                notes: t.notes,
                is_completed: t.isCompleted,
                priority: t.priority.rawValue,
                created_at: isoFormatter.string(from: t.createdAt),
                completed_at: t.completedAt.map { isoFormatter.string(from: $0) },
                due_date: t.dueDate.map { isoFormatter.string(from: $0) },
                source_transcription_id: t.sourceTranscriptionID?.uuidString
            )
        }

        try await upsert(table: "todos", payloads: payloads)
        todos.forEach { $0.isSynced = true }
    }

    private func upsert<T: Encodable>(table: String, payloads: [T]) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("rest/v1/\(table)"))
        request.httpMethod = "POST"
        defaultHeaders.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        request.setValue("resolution=merge-duplicates", forHTTPHeaderField: "Prefer")
        request.httpBody = try JSONEncoder().encode(payloads)

        let (_, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }
}
