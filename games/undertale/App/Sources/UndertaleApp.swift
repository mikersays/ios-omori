import AVFoundation
import SwiftUI

@main
struct UndertaleApp: App {
    init() {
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
