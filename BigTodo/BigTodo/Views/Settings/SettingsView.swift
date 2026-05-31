import SwiftUI
import SwiftData
import Speech
import AVFoundation

struct SettingsView: View {
    @EnvironmentObject var audioService: AudioRecorderService
    @Environment(\.modelContext) private var modelContext
    @State private var syncService: SupabaseSyncService?
    @State private var showingClearConfirm = false
    @State private var micPermission: AVAudioApplication.recordPermission = .undetermined
    @State private var speechPermission: SFSpeechRecognizerAuthorizationStatus = .notDetermined

    var body: some View {
        NavigationStack {
            List {
                permissionsSection
                syncSection
                storageSection
                aboutSection
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                refreshPermissionStatus()
                if syncService == nil {
                    syncService = SupabaseSyncService(modelContext: modelContext)
                }
            }
        }
    }

    private var permissionsSection: some View {
        Section("Permissions") {
            PermissionRow(
                title: "Microphone",
                description: "Required for audio recording",
                icon: "mic.fill",
                color: .red,
                status: micPermissionStatus
            ) {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }

            PermissionRow(
                title: "Speech Recognition",
                description: "Required for transcription",
                icon: "waveform",
                color: .blue,
                status: speechPermissionStatus
            ) {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
        }
    }

    private var syncSection: some View {
        Section("Sync") {
            HStack {
                Label("Supabase Sync", systemImage: "arrow.triangle.2.circlepath")
                Spacer()
                if syncService?.isSyncing == true {
                    ProgressView()
                        .scaleEffect(0.8)
                } else {
                    Button("Sync Now") {
                        Task { await syncService?.syncAll() }
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.blue)
                }
            }

            if let lastSync = syncService?.lastSyncDate {
                LabeledContent("Last Synced", value: lastSync.formatted(date: .abbreviated, time: .shortened))
                    .font(.subheadline)
            }

            if let error = syncService?.syncError {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }

    private var storageSection: some View {
        Section("Storage") {
            Button(role: .destructive) {
                showingClearConfirm = true
            } label: {
                Label("Clear All Data", systemImage: "trash")
            }
            .confirmationDialog(
                "Clear All Data",
                isPresented: $showingClearConfirm,
                titleVisibility: .visible
            ) {
                Button("Clear All Data", role: .destructive) {
                    clearAllData()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete all tasks, recordings, and transcriptions from this device.")
            }
        }
    }

    private var aboutSection: some View {
        Section("About") {
            LabeledContent("App", value: "BigTodo")
            LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
            LabeledContent("Build", value: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1")
        }
    }

    private var micPermissionStatus: PermissionStatus {
        switch AVAudioApplication.shared.recordPermission {
        case .granted: return .granted
        case .denied: return .denied
        case .undetermined: return .undetermined
        @unknown default: return .undetermined
        }
    }

    private var speechPermissionStatus: PermissionStatus {
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized: return .granted
        case .denied, .restricted: return .denied
        case .notDetermined: return .undetermined
        @unknown default: return .undetermined
        }
    }

    private func refreshPermissionStatus() {
        micPermission = AVAudioApplication.shared.recordPermission
        speechPermission = SFSpeechRecognizer.authorizationStatus()
    }

    private func clearAllData() {
        try? modelContext.delete(model: TodoItem.self)
        try? modelContext.delete(model: Transcription.self)
        try? modelContext.delete(model: AudioSession.self)
        try? modelContext.save()
    }
}

enum PermissionStatus {
    case granted, denied, undetermined
}

struct PermissionRow: View {
    let title: String
    let description: String
    let icon: String
    let color: Color
    let status: PermissionStatus
    let action: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(color)
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            statusBadge
                .onTapGesture { if status == .denied { action() } }
        }
    }

    private var statusBadge: some View {
        Group {
            switch status {
            case .granted:
                Label("Granted", systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
            case .denied:
                Label("Denied", systemImage: "xmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
            case .undetermined:
                Label("Required", systemImage: "questionmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .labelStyle(.titleAndIcon)
    }
}
