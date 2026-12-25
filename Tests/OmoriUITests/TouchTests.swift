import XCTest

/// Sends real system touches. tools/tests/8-touch-page.js logs what the game does.
final class TouchTests: XCTestCase {
    func testJoystickButtonsAndSuspend() {
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launchEnvironment["OMORI_TEST"] = ProcessInfo.processInfo.environment["OMORI_TEST"]
        app.launch()
        XCTAssertTrue(app.staticTexts["READY"].waitForExistence(timeout: 60))

        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.16, dy: 0.6))
        for (x, y) in [(-45, 0), (45, 0), (0, -45), (0, 45)] {
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: x, dy: y)),
                        withVelocity: .fast, thenHoldForDuration: 0.6)
        }
        // From the screen's edge, where a system gesture could take the touch.
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.004, dy: 0.6))
        edge.press(forDuration: 0.05, thenDragTo: edge.withOffset(CGVector(dx: 60, dy: 0)),
                   withVelocity: .fast, thenHoldForDuration: 0.6)

        openAndCloseCheats(app)
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10) || app.state == .runningBackgroundSuspended)
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        // iOS reports the foreground before its zoom animation ends, and a tap
        // during the animation lands in the wrong place.
        Thread.sleep(forTimeInterval: 2)

        openAndCloseCheats(app)
    }

    private func openAndCloseCheats(_ app: XCUIApplication) {
        app.buttons["Cheats"].tap()
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 5))
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons["Close"].waitForNonExistence(timeout: 5))
    }
}
