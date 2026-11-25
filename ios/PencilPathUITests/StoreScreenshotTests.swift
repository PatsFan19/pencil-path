import XCTest

/// Captures App Store screenshots. Skipped in normal test runs; run ios/scripts/store-screenshots.sh,
/// which sets PP_SCREENSHOT_DIR (passed to the test runner as TEST_RUNNER_PP_SCREENSHOT_DIR).
final class StoreScreenshotTests: XCTestCase {
    func testCaptureStoreScreenshots() throws {
        guard let dir = ProcessInfo.processInfo.environment["PP_SCREENSHOT_DIR"], !dir.isEmpty else {
            throw XCTSkip("Set PP_SCREENSHOT_DIR to capture screenshots.")
        }
        let device = ProcessInfo.processInfo.environment["PP_DEVICE_NAME"] ?? "device"
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-seedDemo"]
        app.launch()

        func shot(_ n: Int, _ name: String) throws {
            sleep(1)
            let url = URL(fileURLWithPath: dir).appendingPathComponent("\(device)-\(n)-\(name).png")
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: url)
        }

        try shot(1, "home")

        app.buttons["nextLesson"].tap()
        XCTAssertTrue(app.buttons["startQuestions"].waitForExistence(timeout: 5))
        try shot(2, "rule")

        // The demo writer's next lesson is "Special Names". Its first question: tap the words that need capitals.
        app.buttons["startQuestions"].tap()
        for word in ["on", "monday", "atlanta."] {
            let token = app.buttons[word]
            if token.waitForExistence(timeout: 3) { token.tap() }
        }
        app.buttons["check"].tap()
        try shot(3, "feedback")

        app.navigationBars.buttons.element(boundBy: 0).tap()
        let write = app.buttons["g3.u1.w1.write"]
        XCTAssertTrue(write.waitForExistence(timeout: 5))
        write.tap()
        let editor = app.textViews["writingEditor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.tap()
        editor.typeText("On Saturday I went to the park with Grandpa. Have you ever fed ducks? They ate all our bread!")
        // Leave and come back so the saved draft shows without the keyboard covering it.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(write.waitForExistence(timeout: 5))
        write.tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        try shot(4, "writing")
    }
}
