import Foundation
import SwiftData

@Model
final class TodoItem {
    var id: UUID
    var title: String
    var notes: String
    var isCompleted: Bool
    var priority: TodoPriority
    var createdAt: Date
    var completedAt: Date?
    var dueDate: Date?
    var sourceTranscriptionID: UUID?
    var supabaseID: String?
    var isSynced: Bool

    @Relationship(deleteRule: .nullify)
    var transcription: Transcription?

    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        isCompleted: Bool = false,
        priority: TodoPriority = .medium,
        createdAt: Date = Date(),
        completedAt: Date? = nil,
        dueDate: Date? = nil,
        sourceTranscriptionID: UUID? = nil,
        supabaseID: String? = nil,
        isSynced: Bool = false
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.isCompleted = isCompleted
        self.priority = priority
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.dueDate = dueDate
        self.sourceTranscriptionID = sourceTranscriptionID
        self.supabaseID = supabaseID
        self.isSynced = isSynced
    }
}

enum TodoPriority: String, Codable, CaseIterable {
    case low = "low"
    case medium = "medium"
    case high = "high"

    var displayName: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        }
    }

    var sortOrder: Int {
        switch self {
        case .high: return 0
        case .medium: return 1
        case .low: return 2
        }
    }
}
