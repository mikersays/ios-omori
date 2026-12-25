import AVFoundation
import GameController
import SwiftUI
import WebKit

struct GameView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> GameViewController { GameViewController() }
    func updateUIViewController(_ controller: GameViewController, context: Context) {}
}

/// Hosts the game page and passes app events to it.
final class GameViewController: UIViewController, WKScriptMessageHandler, WKNavigationDelegate {
    private let server = GameServer()
    private var web: WKWebView!
    private var observers: [NSObjectProtocol] = []

    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(server, forURLScheme: GameServer.scheme)
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.add(self, name: "log")
        config.userContentController.add(self, name: "app")

        web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.isScrollEnabled = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.navigationDelegate = self
        #if DEBUG
        web.isInspectable = true
        #endif
        web.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(web)
        // The page fills the screen, because the side bars hold the controls.
        // ios.css keeps the controls below the Dynamic Island.
        NSLayoutConstraint.activate([
            web.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            web.topAnchor.constraint(equalTo: view.topAnchor),
            web.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        observe()
        load()
    }

    private func load() {
        web.load(URLRequest(url: URL(string: "\(GameServer.scheme)://game/index.html")!))
    }

    private func run(_ script: String) {
        web.evaluateJavaScript(script, completionHandler: nil)
    }

    private func observe() {
        func on(_ name: Notification.Name, _ action: @escaping (Notification) -> Void) {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main, using: action))
        }
        on(UIApplication.willResignActiveNotification) { [weak self] _ in 
            self?.run("nwcompat.releaseControls?.(); nwcompat.suspendAudio()")
        }
        on(UIApplication.didBecomeActiveNotification) { [weak self] _ in self?.resumeAudio() }
        on(AVAudioSession.interruptionNotification) { [weak self] note in
            let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            if raw == AVAudioSession.InterruptionType.ended.rawValue { self?.resumeAudio() }
        }
        on(.GCControllerDidConnect) { [weak self] _ in self?.updateControllerState() }
        on(.GCControllerDidDisconnect) { [weak self] _ in self?.updateControllerState() }
    }

    private func resumeAudio() {
        try? AVAudioSession.sharedInstance().setActive(true)
        run("globalThis.nwcompat && nwcompat.resumeAudio()")
        web.becomeFirstResponder()
    }

    /// Hides the touch controls while a controller is connected.
    private func updateControllerState() {
        #if targetEnvironment(simulator)
        // The Simulator always reports a virtual controller.
        let connected = false
        #else
        let connected = GCController.controllers().contains { $0.extendedGamepad != nil }
        #endif
        run("globalThis.nwcompat?.releaseControls?.()")
        run("document.querySelector('.nwcompat-gamepad')?.classList.toggle('controller', \(connected))")
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        web.becomeFirstResponder()
        updateControllerState()
        #if targetEnvironment(simulator)
        runTestScript()
        #endif
    }

    #if targetEnvironment(simulator)
    /// Runs the script that OMORI_TEST names, so tools/sim-test.sh can play.
    private func runTestScript() {
        guard let path = ProcessInfo.processInfo.environment["OMORI_TEST"],
              let source = try? String(contentsOfFile: path, encoding: .utf8) else { return }
        web.callAsyncJavaScript(source, in: nil, in: .page) { [server] result in
            if case .failure(let error) = result { server.log("TEST FAILED: \(error)") }
            server.log("TEST DONE")
        }
    }
    #endif

    /// iOS can end the web process to free memory. Reload to the title screen.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        server.log("app: the web content process ended; reloading")
        load()
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.name == "log" {
            server.log(message.body as? String ?? "")
        } else if message.body as? String == "quit" {
            // Apps should not exit by themselves on iOS, so return to the title.
            load()
        }
    }
}
