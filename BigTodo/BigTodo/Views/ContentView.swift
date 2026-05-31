import SwiftUI
import SwiftData

struct ContentView: View {
    @EnvironmentObject var audioService: AudioRecorderService
    @EnvironmentObject var speechService: SpeechRecognizerService
    @Environment(\.modelContext) private var modelContext
    @State private var selectedTab: AppTab = .tasks
    @State private var pipelineService: TranscriptionPipelineService?

    var body: some View {
        TabView(selection: $selectedTab) {
            TasksView()
                .tabItem {
                    Label("Tasks", systemImage: "checkmark.circle.fill")
                }
                .tag(AppTab.tasks)

            RecordingView()
                .tabItem {
                    Label("Record", systemImage: selectedTab == .recording ? "mic.fill" : "mic")
                }
                .tag(AppTab.recording)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
                .tag(AppTab.settings)
        }
        .tint(.blue)
        .onAppear {
            setupPipeline()
            configureTabBarAppearance()
        }
    }

    private func setupPipeline() {
        guard pipelineService == nil else { return }
        let pipeline = TranscriptionPipelineService(
            speechService: speechService,
            modelContext: modelContext
        )
        pipelineService = pipeline

        audioService.newSessionPublisher
            .sink { url in
                NotificationCenter.default.post(
                    name: .newAudioSessionReady,
                    object: url
                )
            }
            .store(in: &cancellableSet)
    }

    private func configureTabBarAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor.systemBackground
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    @State private var cancellableSet = Set<AnyCancellable>()
}

enum AppTab: Hashable {
    case tasks
    case recording
    case settings
}
