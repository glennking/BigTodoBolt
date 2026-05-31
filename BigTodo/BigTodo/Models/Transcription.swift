import Foundation
import SwiftData

@Model
final class Transcription {
    var id: UUID
    var text: String
    var confidence: Double
    var timestampStart: Double
    var timestampEnd: Double
    var createdAt: Date
    var extractedTodoCount: Int
    var supabaseID: String?
    var isSynced: Bool

    @Relationship(deleteRule: .nullify)
    var audioSession: AudioSession?

    @Relationship(deleteRule: .nullify, inverse: \TodoItem.transcription)
    var extractedTodos: [TodoItem]

    init(
        id: UUID = UUID(),
        text: String,
        confidence: Double = 1.0,
        timestampStart: Double = 0,
        timestampEnd: Double = 0,
        createdAt: Date = Date(),
        extractedTodoCount: Int = 0,
        supabaseID: String? = nil,
        isSynced: Bool = false
    ) {
        self.id = id
        self.text = text
        self.confidence = confidence
        self.timestampStart = timestampStart
        self.timestampEnd = timestampEnd
        self.createdAt = createdAt
        self.extractedTodoCount = extractedTodoCount
        self.supabaseID = supabaseID
        self.isSynced = isSynced
        self.extractedTodos = []
    }
}
