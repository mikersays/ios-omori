import XCTest

/// Sends real system touches. The app logs each key change to log.txt.
/// UNDERTALE_DATA can name another game's data file.
final class TouchTests: XCTestCase {
    func testControlsAndSuspend() {
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launchEnvironment["UNDERTALE_LOG_KEYS"] = "1"
        app.launchEnvironment["UNDERTALE_RECORD"] = "1"
        app.launchEnvironment["UNDERTALE_DATA"] = ProcessInfo.processInfo.environment["UNDERTALE_DATA"]
        app.launch()
        XCTAssertTrue(app.buttons["Confirm"].waitForExistence(timeout: 20))
        // The interface is still turning to landscape after the launch.
        Thread.sleep(forTimeInterval: 2)

        for name in ["Confirm", "Cancel", "Menu"] { app.buttons[name].tap() }
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.6))
        for (x, y): (CGFloat, CGFloat) in [(-45, 0), (45, 0), (0, -45), (0, 45), (40, 40)] { drag(start, x, y) }
        // From the screen's edge, where a system gesture could take the touch.
        drag(app.coordinate(withNormalizedOffset: CGVector(dx: 0.004, dy: 0.6)), 60, 0)

        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10) || app.state == .runningBackgroundSuspended)
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        // The zoom animation ends after iOS reports the foreground.
        Thread.sleep(forTimeInterval: 2)
        app.buttons["Confirm"].tap()
        Thread.sleep(forTimeInterval: 3) // Records sound after the return.
    }

    /// Holds Escape, which closes the game, and then starts it again.
    func testRestartAfterQuit() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("quit.txt")
        try "- 60\nescape 120\n".write(to: file, atomically: true, encoding: .utf8)
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launchEnvironment["UNDERTALE_PLAY"] = file.path
        app.launchEnvironment["UNDERTALE_SPEED"] = "10"
        app.launch()
        let message = app.staticTexts["Tap or press a button to start again."]
        XCTAssertTrue(message.waitForExistence(timeout: 20))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5)).tap()
        XCTAssertTrue(message.waitForNonExistence(timeout: 5))
    }

    private func drag(_ start: XCUICoordinate, _ x: CGFloat, _ y: CGFloat) {
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: x, dy: y)),
                    withVelocity: .fast, thenHoldForDuration: 0.3)
    }
}
