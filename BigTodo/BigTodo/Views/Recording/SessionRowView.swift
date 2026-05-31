import SwiftUI
import SwiftData

struct SessionRowView: View {
    let session: AudioSession

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(
                    session.startedAt.formatted(date: .abbreviated, time: .shortened),
                    systemImage: "mic.circle.fill"
                )
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.primary)

                Spacer()

                Text(formatDuration(session.durationSeconds))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if let firstTranscription = session.transcriptions.first {
                Text(firstTranscription.text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            HStack(spacing: 12) {
                Label("\(session.transcriptions.count) transcript(s)", systemImage: "text.bubble")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                let totalTodos = session.transcriptions.reduce(0) { $0 + $1.extractedTodoCount }
                if totalTodos > 0 {
                    Label("\(totalTodos) task(s) found", systemImage: "checkmark.circle")
                        .font(.caption2)
                        .foregroundStyle(.blue)
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func formatDuration(_ seconds: Double) -> String {
        let m = Int(seconds) / 60
        let s = Int(seconds) % 60
        return String(format: "%02d:%02d", m, s)
    }
}
