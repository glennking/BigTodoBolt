import UIKit
import AVFoundation

class AppDelegate: NSObject, UIApplicationDelegate, ObservableObject {
    let audioService = AudioRecorderService()
    let speechService = SpeechRecognizerService()

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        configureAudioSession()
        return true
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        Task {
            await audioService.requestPermissions()
            await speechService.requestPermissions()
        }
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        audioService.handleAppEnteringBackground()
    }

    func applicationWillTerminate(_ application: UIApplication) {
        audioService.stopRecording()
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(
                .playAndRecord,
                mode: .default,
                options: [.defaultToSpeaker, .allowBluetooth, .mixWithOthers]
            )
            try session.setActive(true)
        } catch {
            print("Failed to configure audio session: \(error)")
        }
    }
}
