import SwiftUI
import SwiftData

struct RecordingView: View {
    @EnvironmentObject var audioService: AudioRecorderService
    @EnvironmentObject var speechService: SpeechRecognizerService
    @Query(
        filter: #Predicate<AudioSession> { $0.isProcessed == true },
        sort: [SortDescriptor(\AudioSession.startedAt, order: .reverse)]
    ) private var recentSessions: [AudioSession]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                recordingStatusCard
                    .padding(.horizontal, 20)
                    .padding(.top, 24)

                if !speechService.liveTranscript.isEmpty {
                    liveTranscriptBanner
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                }

                recordButton
                    .padding(.top, 32)

                Divider()
                    .padding(.top, 32)

                recentSessionsList
            }
            .navigationTitle("Recording")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var recordingStatusCard: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.15))
                    .frame(width: 56, height: 56)
                Image(systemName: statusIcon)
                    .font(.title2)
                    .foregroundStyle(statusColor)
                if audioService.isRecording {
                    Circle()
                        .stroke(statusColor.opacity(0.4), lineWidth: 2)
                        .frame(width: 64, height: 64)
                        .scaleEffect(audioService.isRecording ? 1.15 : 1.0)
                        .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: audioService.isRecording)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(statusTitle)
                    .font(.headline)
                Text(statusSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if audioService.isRecording {
                Text(formatDuration(audioService.elapsedSeconds))
                    .font(.title3.monospacedDigit())
                    .fontWeight(.semibold)
                    .foregroundStyle(.red)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var liveTranscriptBanner: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Live Transcript", systemImage: "waveform")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            Text(speechService.liveTranscript)
                .font(.footnote)
                .foregroundStyle(.primary)
                .lineLimit(3)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var recordButton: some View {
        Button {
            handleRecordButtonTap()
        } label: {
            ZStack {
                Circle()
                    .fill(audioService.isRecording ? Color.red : Color.blue)
                    .frame(width: 80, height: 80)
                    .shadow(color: (audioService.isRecording ? Color.red : Color.blue).opacity(0.4), radius: 12, x: 0, y: 6)

                if audioService.isRecording {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white)
                        .frame(width: 28, height: 28)
                } else {
                    Image(systemName: "mic.fill")
                        .font(.title)
                        .foregroundStyle(.white)
                }
            }
        }
        .buttonStyle(.plain)
        .scaleEffect(audioService.isRecording ? 1.0 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: audioService.isRecording)
    }

    private var recentSessionsList: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Recent Sessions")
                .font(.headline)
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 8)

            if recentSessions.isEmpty {
                Text("No processed sessions yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(recentSessions.prefix(10)) { session in
                            SessionRowView(session: session)
                                .padding(.horizontal, 20)
                        }
                    }
                    .padding(.bottom, 20)
                }
            }
        }
    }

    private func handleRecordButtonTap() {
        if audioService.isRecording {
            audioService.stopRecording()
        } else {
            audioService.startRecording()
        }
    }

    private var statusColor: Color {
        switch audioService.state {
        case .recording: return .red
        case .paused: return .orange
        case .error: return .red
        default: return .blue
        }
    }

    private var statusIcon: String {
        switch audioService.state {
        case .recording: return "mic.fill"
        case .paused: return "mic.badge.plus"
        case .error: return "exclamationmark.triangle.fill"
        default: return "mic.slash"
        }
    }

    private var statusTitle: String {
        switch audioService.state {
        case .recording: return "Recording"
        case .paused: return "Paused"
        case .stopped: return "Stopped"
        case .error: return "Error"
        default: return "Ready"
        }
    }

    private var statusSubtitle: String {
        switch audioService.state {
        case .recording: return "Capturing your audio"
        case .paused: return "Recording paused"
        case .error(let err): return err.localizedDescription
        default: return "Tap to start recording"
        }
    }

    private func formatDuration(_ seconds: Double) -> String {
        let h = Int(seconds) / 3600
        let m = (Int(seconds) % 3600) / 60
        let s = Int(seconds) % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }
}
