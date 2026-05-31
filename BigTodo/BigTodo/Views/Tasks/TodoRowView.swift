import SwiftUI
import SwiftData

struct TodoRowView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var todo: TodoItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    todo.isCompleted.toggle()
                    todo.completedAt = todo.isCompleted ? Date() : nil
                    todo.isSynced = false
                    try? modelContext.save()
                }
            } label: {
                Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(todo.isCompleted ? .blue : .secondary)
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(todo.title)
                    .font(.body)
                    .fontWeight(.medium)
                    .strikethrough(todo.isCompleted, color: .secondary)
                    .foregroundStyle(todo.isCompleted ? .secondary : .primary)
                    .lineLimit(2)

                if !todo.notes.isEmpty {
                    Text(todo.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                HStack(spacing: 8) {
                    priorityBadge
                    if let dueDate = todo.dueDate {
                        dueDateLabel(dueDate)
                    }
                    if todo.transcription != nil {
                        Label("Auto", systemImage: "mic.fill")
                            .font(.caption2)
                            .foregroundStyle(.blue.opacity(0.7))
                            .labelStyle(.titleAndIcon)
                    }
                }
            }

            Spacer()
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    private var priorityBadge: some View {
        Text(todo.priority.displayName)
            .font(.caption2)
            .fontWeight(.semibold)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(priorityColor.opacity(0.15))
            .foregroundStyle(priorityColor)
            .clipShape(Capsule())
    }

    private func dueDateLabel(_ date: Date) -> some View {
        Label(date.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
            .font(.caption2)
            .foregroundStyle(date < Date() && !todo.isCompleted ? .red : .secondary)
            .labelStyle(.titleAndIcon)
    }

    private var priorityColor: Color {
        switch todo.priority {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }
}
