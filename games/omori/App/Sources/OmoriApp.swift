import AVFoundation
import SwiftUI

@main
struct OmoriApp: App {
    init() {
        // .playback keeps the sound on when the ring switch is silent.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        UIApplication.shared.isIdleTimerDisabled = true
    }

    var body: some Scene {
        WindowGroup {
            GameView()
                .ignoresSafeArea()
                .background(.black)
                .persistentSystemOverlays(.hidden)
                .statusBarHidden()
        }
    }
}
