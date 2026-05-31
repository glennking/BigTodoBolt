import Foundation
import SwiftData

@Model
final class AudioSession {
    var id: UUID
    var startedAt: Date
    var endedAt: Date?
    var fileURL: String
    var durationSeconds: Double
    var isProcessed: Bool
    var supabaseID: String?
    var isSynced: Bool

    @Relationship(deleteRule: .cascade, inverse: \Transcription.audioSession)
    var transcriptions: [Transcription]

    init(
        id: UUID = UUID(),
        startedAt: Date = Date(),
        endedAt: Date? = nil,
        fileURL: String,
        durationSeconds: Double = 0,
        isProcessed: Bool = false,
        supabaseID: String? = nil,
        isSynced: Bool = false
    ) {
        self.id = id
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.fileURL = fileURL
        self.durationSeconds = durationSeconds
        self.isProcessed = isProcessed
        self.supabaseID = supabaseID
        self.isSynced = isSynced
        self.transcriptions = []
    }

    var duration: TimeInterval {
        if let endedAt {
            return endedAt.timeIntervalSince(startedAt)
        }
        return Date().timeIntervalSince(startedAt)
    }
}
