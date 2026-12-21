import AVFoundation
import SwiftUI

@main
struct OpenLinguaApp: App {
    init() {
        configureAudioSession()
    }

    var body: some Scene {
        WindowGroup {
            WebViewContainer()
                .background(Color.black.ignoresSafeArea())
                .preferredColorScheme(.dark)
        }
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(
                .playback,
                mode: .spokenAudio,
                options: [.duckOthers]
            )
            try session.setActive(true)
        } catch {
            // Keep running; WebKit audio and speechSynthesis still work as best-effort.
        }
    }
}
