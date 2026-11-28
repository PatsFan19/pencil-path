import XCTest

/// End-to-end: create a writer, play one full lesson, and finish one writing challenge.
/// The app starts from an empty progress file when launched with -uiTesting.
final class PencilPathUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()
        createWriter()
    }

    private func createWriter() {
        app.buttons["addWriter"].tap()
        let name = app.textFields["profileName"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Robin")
        app.buttons["saveProfile"].tap()
        XCTAssertTrue(app.staticTexts["Hi, Robin!"].waitForExistence(timeout: 5))
    }

    /// Finds an element by accessibility identifier whatever its type.
    private func any(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func tapOption(_ label: String) {
        let button = app.buttons[label]
        XCTAssertTrue(button.waitForExistence(timeout: 5), "missing option \(label)")
        button.tap()
    }

    private func next() {
        let next = app.buttons["nextQuestion"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        next.tap()
    }

    /// Week 1, Day 1 "Capital Letters": 4 right (mc, tap, mc, mc) and 2 wrong (both fix questions left unfixed).
    func testFullLesson() {
        app.buttons["nextLesson"].tap()
        XCTAssertTrue(app.buttons["startQuestions"].waitForExistence(timeout: 5))
        app.buttons["startQuestions"].tap()

        // Q1 mc
        tapOption("My dog likes to run.")
        XCTAssertTrue(any("feedbackRight").waitForExistence(timeout: 5), "first answer should be right")
        next()

        // Q2 fix: check without fixing -> wrong
        app.buttons["check"].tap()
        XCTAssertTrue(any("feedbackWrong").waitForExistence(timeout: 5))
        next()

        // Q3 tap: yesterday, sam, i
        for word in ["yesterday", "sam", "i"] { tapOption(word) }
        app.buttons["check"].tap()
        next()

        // Q4 mc
        tapOption("I")
        next()

        // Q5 fix: wrong
        app.buttons["check"].tap()
        next()

        // Q6 mc
        tapOption("Max the cat")
        let seeStars = app.buttons["nextQuestion"]
        XCTAssertTrue(seeStars.waitForExistence(timeout: 5))
        XCTAssertEqual(seeStars.label, "See my stars")
        seeStars.tap()

        let summary = app.staticTexts["resultSummary"]
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        XCTAssertEqual(summary.label, "You got 4 of 6 right on the first try.")
        XCTAssertTrue(app.staticTexts["Great work, Robin!"].exists)
        XCTAssertTrue(app.buttons["nextStep"].label.contains("End Marks"))
    }

    /// Grade 4 essays build across weeks: work from the plan challenge carries into the draft challenge.
    func testWritingCarriesForward() {
        app.buttons["Grade 4"].tap()
        func open(_ id: String) {
            let card = app.buttons[id]
            var tries = 0
            while !card.isHittable && tries < 20 { app.swipeUp(); tries += 1 }
            card.tap()
        }

        open("g4.u2.w2.write")
        let topic = app.textFields["My topic sentence"]
        XCTAssertTrue(topic.waitForExistence(timeout: 5), "plan step comes first")
        topic.tap()
        topic.typeText("The aquarium is the best field trip.")
        let start = app.buttons["Start my draft"]
        if !start.isHittable { app.swipeUp() }
        start.tap()
        let editor = app.textViews["writingEditor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.tap()
        editor.typeText("Have you ever touched a sea star?")
        app.navigationBars.buttons.element(boundBy: 0).tap()

        open("g4.u2.w3.write")
        XCTAssertTrue(any("carriedForward").waitForExistence(timeout: 5), "shows where the work came from")
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        XCTAssertTrue((editor.value as? String)?.contains("sea star") == true, "draft starts from the earlier text")
        XCTAssertTrue(any("planSummary").exists, "the plan came along too")
    }

    /// The parent area opens only after the gate question is answered correctly.
    func testParentalGate() throws {
        let grownUps = app.buttons["grownUps"]
        var tries = 0
        while !grownUps.isHittable && tries < 40 { app.swipeUp(); tries += 1 }
        grownUps.tap()

        let question = app.staticTexts["gateQuestion"]
        XCTAssertTrue(question.waitForExistence(timeout: 5))
        let answer = app.textFields["gateAnswer"]

        // A wrong answer keeps the parent area locked and asks a new question.
        answer.tap()
        answer.typeText("1")
        app.buttons["gateContinue"].tap()
        XCTAssertFalse(app.navigationBars["Parent area"].exists)

        // Solve the question shown, written in words like "fourteen times seventeen".
        let words = ["twelve": 12, "thirteen": 13, "fourteen": 14, "fifteen": 15,
                     "sixteen": 16, "seventeen": 17, "eighteen": 18, "nineteen": 19]
        let found = question.label.lowercased().split(whereSeparator: { !$0.isLetter }).compactMap { words[String($0)] }
        XCTAssertEqual(found.count, 2, "question: \(question.label)")
        answer.tap()
        answer.typeText(String(found[0] * found[1]))
        app.buttons["gateContinue"].tap()

        XCTAssertTrue(app.navigationBars["Parent area"].waitForExistence(timeout: 5))
        XCTAssertTrue(any("parent-Robin").exists)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["Hi, Robin!"].waitForExistence(timeout: 5))
    }

    /// Xcode's built-in accessibility audit (labels, contrast, hit areas, Dynamic Type) on the main screens.
    func testAccessibilityAudit() throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("The audit API needs iOS 17 or later.") }
        func audit(_ screen: String) throws {
            try app.performAccessibilityAudit { issue in
                let label = issue.element?.label ?? ""
                print("AUDIT [\(screen)]:", issue.compactDescription, "|", label)
                return false
            }
        }
        try audit("home")
        app.buttons["nextLesson"].tap()
        XCTAssertTrue(app.buttons["startQuestions"].waitForExistence(timeout: 5))
        sleep(1)
        try audit("rule")
        app.buttons["startQuestions"].tap()
        sleep(1)
        try audit("question")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let card = app.buttons["g3.u1.w1.write"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        var tries = 0
        while !card.isHittable && tries < 10 { app.swipeUp(); tries += 1 }
        card.tap()
        XCTAssertTrue(app.textViews["writingEditor"].waitForExistence(timeout: 5))
        sleep(1)
        try audit("writing")
        // The audit changes the text size while it runs. The child must still be in the writing
        // challenge afterward, not popped back to the home screen.
        XCTAssertTrue(app.textViews["writingEditor"].exists, "changing the text size must not leave the lesson")
    }

    func testWritingChallenge() {
        let card = app.buttons["g3.u1.w1.write"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()

        let editor = app.textViews["writingEditor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        let finish = app.buttons["finishWriting"]
        XCTAssertFalse(finish.isEnabled, "too short to finish")

        editor.tap()
        editor.typeText("On Sunday I baked bread with Dad. Have you ever made bread? It was so good!")
        XCTAssertTrue(any("autoChecks").exists)

        // Leave and come back: the draft is saved.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        XCTAssertTrue((editor.value as? String)?.contains("baked bread") == true)

        if !finish.isHittable { app.swipeUp() }
        finish.tap()
        XCTAssertTrue(any("writingSaved").waitForExistence(timeout: 5))
    }
}
