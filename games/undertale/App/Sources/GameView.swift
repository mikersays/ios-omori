import AVFoundation
import GameController
import SwiftUI

struct GameView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> GameViewController { GameViewController() }
    func updateUIViewController(_ controller: GameViewController, context: Context) {}
}

/// Runs the engine once per game frame, and passes input and app events to it.
final class GameViewController: UIViewController {
    private let frameView = FrameView()
    private let controls = ControlsView()
    private let message = UILabel()
    private var link: CADisplayLink?
    private var running = false
    private var last: CFTimeInterval = 0
    private var owed: CFTimeInterval = 0
    private var holders: [Key: Set<String>] = [:]

    private let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    private var dataPath = Bundle.main.bundlePath + "/game/data.win"
    private var stepsPerTick = 0 // Zero means normal speed. Only tests change it.
    private var stopFrame = Int.max
    private var logsKeys = false
    private var playPath: String?
    private var playedLine = 0
    private var held: [Key] = []
    private var heldSteps = 0

    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }
    override var canBecomeFirstResponder: Bool { true }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        message.textColor = .white
        message.font = .monospacedSystemFont(ofSize: 18, weight: .regular)
        message.textAlignment = .center
        message.numberOfLines = 0
        controls.onKey = { [weak self] key, down in self?.press(key, down, from: "touch") }
        controls.onTouch = { [weak self] in self?.restartIfEnded() ?? false }
        for subview in [frameView, message, controls] { view.addSubview(subview) }

        game_log_to(documents.appendingPathComponent("log.txt").path)
        #if targetEnvironment(simulator)
        readTestSettings()
        #endif
        observe()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // The Simulator draws OpenGL ES without a GPU, so fast tests use fewer pixels.
        frameView.contentScaleFactor = stepsPerTick > 0 ? 1 : view.window?.screen.nativeScale ?? UIScreen.main.nativeScale
        frameView.bounds.size = FrameView.fit(in: view.bounds.size, scale: frameView.contentScaleFactor)
        frameView.center = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
        controls.frame = view.bounds
        controls.barWidth = frameView.frame.minX
        message.frame = view.bounds.insetBy(dx: 40, dy: 40)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        becomeFirstResponder()
        guard link == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(tick))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        self.link = link
        updateControllers()
        start()
    }

    // MARK: - Game

    private func start() {
        view.layoutIfNeeded()
        frameView.layoutIfNeeded()
        EAGLContext.setCurrent(frameView.context)
        let begin = CACurrentMediaTime()
        // Before the engine opens the audio device.
        activateAudio()
        running = game_start(dataPath, documents.appendingPathComponent("save").path, frameView.framebuffer)
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.environment["UNDERTALE_RECORD"] != nil {
            game_record_sound(documents.appendingPathComponent("sound.f32").path)
        }
        #endif
        message.text = running ? nil : "The game data did not load.\nSee log.txt in the Files app."
        game_log(String(format: "app: started in %.1f s, %d x %d pixels", CACurrentMediaTime() - begin,
                        frameView.width, frameView.height))
        last = 0
        owed = 0
    }

    @objc private func tick(_ link: CADisplayLink) {
        guard running, UIApplication.shared.applicationState == .active else {
            last = 0
            return
        }
        let elapsed = last == 0 ? 0 : link.timestamp - last
        last = link.timestamp
        #if targetEnvironment(simulator)
        if playPath != nil { return playCommands() }
        #endif
        if stepsPerTick > 0 {
            // Presenting waits for the display, so show only the last step.
            for index in 1...stepsPerTick where running {
                step(seconds: 1 / game_rate(), show: index == stepsPerTick || Int(game_frame()) + 1 >= stopFrame)
            }
            return
        }
        // The game runs at its own rate, 30 frames per second in most rooms.
        let interval = 1 / game_rate()
        owed = min(owed + elapsed, interval * 2)
        if owed >= interval - 0.002 {
            owed -= interval
            step(seconds: interval)
        }
    }

    private func step(seconds: Double, show: Bool = true) {
        guard Int(game_frame()) < stopFrame else { return finishTest() }
        EAGLContext.setCurrent(frameView.context)
        switch game_step(Int32(frameView.width), Int32(frameView.height), Float(seconds)) {
        case GAME_SHOW: if show { frameView.present() }
        case GAME_SKIP: break
        default: end()
        }
    }

    /// The game can close itself. iOS apps stay open, so offer a new start.
    private func end() {
        running = false
        controls.releaseAll()
        game_stop()
        game_log("app: the game closed itself")
        frameView.isHidden = true
        message.text = "Tap or press a button to start again."
    }

    private func restartIfEnded() -> Bool {
        guard frameView.isHidden else { return false }
        frameView.isHidden = false
        start()
        return true
    }

    // MARK: - Input

    /// Several sources can hold one key. It lifts when the last one lets go.
    private func press(_ key: Key, _ down: Bool, from source: String) {
        if down, restartIfEnded() { return }
        let wasDown = holders[key]?.isEmpty == false
        if down { holders[key, default: []].insert(source) } else { holders[key]?.remove(source) }
        let isDown = holders[key]?.isEmpty == false
        guard wasDown != isDown else { return }
        game_key(Int32(key.rawValue), isDown)
        if logsKeys { game_log("TEST key \(key) \(isDown ? "down" : "up")") }
    }

    private func releaseKeys() {
        controls.releaseAll()
        for key in Key.allCases {
            for source in holders[key] ?? [] { press(key, false, from: source) }
        }
    }

    private static let keyboard: [UIKeyboardHIDUsage: Key] = [
        .keyboardLeftArrow: .left, .keyboardRightArrow: .right, .keyboardUpArrow: .up, .keyboardDownArrow: .down,
        .keyboardZ: .z, .keyboardX: .x, .keyboardC: .c, .keyboardReturnOrEnter: .enter,
        .keyboardLeftShift: .shift, .keyboardRightShift: .shift,
        .keyboardLeftControl: .control, .keyboardRightControl: .control,
    ]

    private func handle(_ presses: Set<UIPress>, down: Bool) -> Bool {
        let keys = presses.compactMap { $0.key.flatMap { Self.keyboard[$0.keyCode] } }
        for key in keys { press(key, down, from: "keyboard") }
        return !keys.isEmpty
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if !handle(presses, down: true) { super.pressesBegan(presses, with: event) }
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if !handle(presses, down: false) { super.pressesEnded(presses, with: event) }
    }

    override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if !handle(presses, down: false) { super.pressesCancelled(presses, with: event) }
    }

    /// Maps each controller to the keyboard keys, and hides the touch controls.
    private func updateControllers() {
        releaseKeys()
        let pads = GCController.controllers().compactMap(\.extendedGamepad)
        #if targetEnvironment(simulator)
        // The Simulator always reports a virtual controller.
        controls.isHidden = false
        #else
        controls.isHidden = !pads.isEmpty
        #endif
        for pad in pads {
            func map(_ input: GCControllerButtonInput?, _ key: Key, _ source: String) {
                input?.pressedChangedHandler = { [weak self] _, _, down in self?.press(key, down, from: source) }
            }
            map(pad.buttonA, .z, "a")
            map(pad.buttonB, .x, "b")
            map(pad.buttonX, .c, "x")
            map(pad.buttonY, .c, "y")
            map(pad.buttonMenu, .c, "menu")
            for (stick, name) in [(pad.dpad, "dpad"), (pad.leftThumbstick, "stick")] {
                stick.valueChangedHandler = { [weak self] _, x, y in
                    let held = hypot(x, y) < 0.35 ? [] : ControlsView.directions(
                        x: CGFloat(x) * 100, y: CGFloat(-y) * 100, current: self?.directions(from: name) ?? [])
                    for key in [Key.left, .right, .up, .down] { self?.press(key, held.contains(key), from: name) }
                }
            }
        }
    }

    private func directions(from source: String) -> Set<Key> {
        Set([Key.left, .right, .up, .down].filter { holders[$0]?.contains(source) == true })
    }

    // MARK: - App events

    private func observe() {
        func on(_ name: Notification.Name, _ action: @escaping (Notification) -> Void) {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main, using: action)
        }
        on(UIApplication.willResignActiveNotification) { [weak self] _ in
            self?.releaseKeys()
            game_suspend_audio()
            // OpenGL ES must not draw in the background.
            glFinish()
        }
        on(UIApplication.didBecomeActiveNotification) { [weak self] _ in self?.resume() }
        on(AVAudioSession.interruptionNotification) { [weak self] note in
            let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            if raw == AVAudioSession.InterruptionType.ended.rawValue { self?.resume() }
        }
        on(.GCControllerDidConnect) { [weak self] _ in self?.updateControllers() }
        on(.GCControllerDidDisconnect) { [weak self] _ in self?.updateControllers() }
    }

    private func resume() {
        guard running else { return }
        activateAudio()
        game_resume_audio()
        becomeFirstResponder()
    }

    /// Playback only, which also ignores the ring switch.
    private func activateAudio() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setPreferredSampleRate(48000)
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    // MARK: - Tests

    private func finishTest() {
        stepsPerTick = 0
        running = false
        game_log("TEST DONE at frame \(game_frame())")
    }

    #if targetEnvironment(simulator)
    /// tools/sim-test.sh sets these variables.
    private func readTestSettings() {
        let settings = ProcessInfo.processInfo.environment
        if let path = settings["UNDERTALE_DATA"] { dataPath = path }
        if let path = settings["UNDERTALE_INPUTS"] { game_play_inputs(path) }
        playPath = settings["UNDERTALE_PLAY"]
        logsKeys = settings["UNDERTALE_LOG_KEYS"] != nil
        stepsPerTick = Int(settings["UNDERTALE_SPEED"] ?? "") ?? 0
        stopFrame = Int(settings["UNDERTALE_STOP"] ?? "") ?? .max
    }

    /// Plays commands that tools/play.sh adds to a file, one per line, and stops
    /// the game between them. "right+x 30" holds two keys for 30 steps, "- 10"
    /// waits, and "list" logs the objects in the room.
    private func playCommands() {
        for index in 1...max(stepsPerTick, 1) where running {
            if heldSteps == 0 {
                for key in held { press(key, false, from: "test") }
                held = []
                let lines = ((try? String(contentsOfFile: playPath!, encoding: .utf8)) ?? "").split(separator: "\n")
                guard playedLine < lines.count else { return }
                let words = lines[playedLine].split(separator: " ")
                playedLine += 1
                if words[0] == "state" || words[0] == "list" {
                    game_log_state(words[0] == "list")
                    game_log("TEST PLAYED \(playedLine)")
                    return
                }
                held = words[0].split(separator: "+").compactMap { name in Key.allCases.first { "\($0)" == name } }
                heldSteps = Int(words[1])!
                for key in held { press(key, true, from: "test") }
            }
            heldSteps -= 1
            step(seconds: 1 / game_rate(), show: index == stepsPerTick || heldSteps == 0)
        }
    }
    #endif
}
