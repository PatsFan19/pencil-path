import XCTest
@testable import PencilPath

final class AnswerCheckerTests: XCTestCase {

    // MARK: Normalizing

    func testNormalizeStraightensCurlyQuotes() {
        XCTAssertEqual(AnswerChecker.normalize("\u{201C}I\u{2019}m here,\u{201D} said Mia."), "\"I'm here,\" said Mia.")
        XCTAssertEqual(AnswerChecker.normalize("\u{2018}hi\u{2019}"), "'hi'")
    }

    func testNormalizeCollapsesSpacesAndTrims() {
        XCTAssertEqual(AnswerChecker.normalize("   The  bus \n was   late.  "), "The bus was late.")
    }

    func testNormalizeRemovesSpaceBeforePunctuation() {
        XCTAssertEqual(AnswerChecker.normalize("We saw lions , tigers , and bears !"), "We saw lions, tigers, and bears!")
        XCTAssertEqual(AnswerChecker.normalize("Wait ; then go : now ?"), "Wait; then go: now?")
    }

    func testNormalizeKeepsCapitals() {
        XCTAssertNotEqual(AnswerChecker.normalize("the bus"), AnswerChecker.normalize("The bus"))
    }

    // MARK: mc

    func testMultipleChoice() {
        let q = makeQuestion(#"{"id":"q","type":"mc","prompt":"p","why":"w","options":["a","b","c"],"answer":1}"#)
        XCTAssertTrue(AnswerChecker.checkMultipleChoice(q, picked: 1))
        XCTAssertFalse(AnswerChecker.checkMultipleChoice(q, picked: 0))
        XCTAssertEqual(AnswerChecker.correctAnswerText(q), "b")
    }

    // MARK: tap

    func testTapNeedsExactlyTheRightWords() {
        let q = makeQuestion(#"{"id":"q","type":"tap","prompt":"p","why":"w","sentence":"yesterday sam and i went to the park.","answer":[0,1,3]}"#)
        XCTAssertTrue(AnswerChecker.checkTap(q, selected: [3, 0, 1]))
        XCTAssertFalse(AnswerChecker.checkTap(q, selected: [0, 1]), "missing a word")
        XCTAssertFalse(AnswerChecker.checkTap(q, selected: [0, 1, 3, 4]), "an extra word")
        XCTAssertEqual(AnswerChecker.correctAnswerText(q), "yesterday, sam, i")
    }

    func testTapWordsKeepPunctuationAndStripItInFeedback() {
        let q = makeQuestion(#"{"id":"q","type":"tap","prompt":"p","why":"w","sentence":"The girl kicked the ball.","answer":[1,4]}"#)
        XCTAssertEqual(q.tapWords, ["The", "girl", "kicked", "the", "ball."])
        XCTAssertEqual(AnswerChecker.correctAnswerText(q), "girl, ball")
    }

    // MARK: fix

    func testFixAcceptsAnyListedAnswer() {
        let q = makeQuestion(#"{"id":"q","type":"fix","prompt":"p","why":"w","sentence":"we won the game","answers":["We won the game!","We won the game."]}"#)
        XCTAssertTrue(AnswerChecker.checkTyped(q, input: "We won the game."))
        XCTAssertTrue(AnswerChecker.checkTyped(q, input: "  We  won the game ! "))
        XCTAssertFalse(AnswerChecker.checkTyped(q, input: "we won the game."), "capital is the skill")
        XCTAssertFalse(AnswerChecker.checkTyped(q, input: "We won the game"), "needs an end mark")
    }

    func testFixWithCurlyApostrophes() {
        let q = makeQuestion(#"{"id":"q","type":"fix","prompt":"p","why":"w","sentence":"its a dogs life","answers":["It's a dog's life."]}"#)
        XCTAssertTrue(AnswerChecker.checkTyped(q, input: "It\u{2019}s a dog\u{2019}s life."))
    }

    func testFixWithPattern() {
        let q = makeQuestion(#"{"id":"q","type":"fix","prompt":"p","why":"w","sentence":"climbed the tall tree.","answers":["My cat climbed the tall tree."],"pattern":"^[A-Z][A-Za-z' ]* climbed the tall tree[.!]$"}"#)
        XCTAssertTrue(AnswerChecker.checkTyped(q, input: "Jamal climbed the tall tree!"))
        XCTAssertTrue(AnswerChecker.checkTyped(q, input: "My cat climbed the tall tree."))
        XCTAssertFalse(AnswerChecker.checkTyped(q, input: "jamal climbed the tall tree."))
        XCTAssertFalse(AnswerChecker.checkTyped(q, input: "climbed the tall tree."))
    }

    // MARK: order

    func testOrder() {
        let q = makeQuestion(#"{"id":"q","type":"order","prompt":"p","why":"w","items":["First.","Next.","Then.","Finally."]}"#)
        XCTAssertTrue(AnswerChecker.checkOrder(q, built: [0, 1, 2, 3]))
        XCTAssertFalse(AnswerChecker.checkOrder(q, built: [1, 0, 2, 3]))
        XCTAssertFalse(AnswerChecker.checkOrder(q, built: [0, 1, 2]), "not finished")
        XCTAssertEqual(AnswerChecker.correctAnswerText(q), "1. First.\n2. Next.\n3. Then.\n4. Finally.")
    }

    // MARK: choose

    func testChooseNeedsEveryBlankRight() {
        let q = makeQuestion(#"{"id":"q","type":"choose","prompt":"p","why":"w","sentence":"I want ___ go ___.","blanks":[{"options":["to","too","two"],"answer":0},{"options":["to","too","two"],"answer":1}]}"#)
        XCTAssertTrue(AnswerChecker.checkChoose(q, picks: [0, 1]))
        XCTAssertFalse(AnswerChecker.checkChoose(q, picks: [0, 0]))
        XCTAssertFalse(AnswerChecker.checkChoose(q, picks: [0, nil]))
        XCTAssertEqual(AnswerChecker.filledSentence(q, picks: [0, nil]), "I want to go ___.")
        XCTAssertEqual(AnswerChecker.correctAnswerText(q), "I want to go too.")
    }

    // MARK: combine

    func testCombineChecksLikeFix() {
        let q = makeQuestion(#"{"id":"q","type":"combine","prompt":"p","why":"w","sentences":["I wore a coat.","It was cold."],"hint":"Use because.","answers":["I wore a coat because it was cold."]}"#)
        XCTAssertTrue(AnswerChecker.checkTyped(q, input: "I wore a coat because it was cold."))
        XCTAssertTrue(AnswerChecker.checkTyped(q, input: "I wore a coat  because it was cold ."))
        XCTAssertFalse(AnswerChecker.checkTyped(q, input: "I wore a coat. It was cold."))
        XCTAssertFalse(AnswerChecker.checkTyped(q, input: ""))
    }
}

final class ScoringTests: XCTestCase {
    func testWebAppStarRuleForSixQuestions() {
        XCTAssertEqual(Scoring.stars(correct: 6, total: 6), 3)
        XCTAssertEqual(Scoring.stars(correct: 5, total: 6), 2)
        XCTAssertEqual(Scoring.stars(correct: 4, total: 6), 2)
        XCTAssertEqual(Scoring.stars(correct: 3, total: 6), 1)
        XCTAssertEqual(Scoring.stars(correct: 0, total: 6), 1)
    }

    func testRunnerCountsFirstTryOnly() {
        let library = ContentLibrary(bundle: appBundle)
        guard let lesson = library.lesson("g3.u1.w1.d1") else { return XCTFail("missing lesson") }
        let runner = LessonRunner(lesson: lesson)
        runner.start()
        for i in 0..<6 {
            runner.submit(correct: i % 2 == 0)
            runner.submit(correct: true)          // a second answer is ignored
            let finished = runner.advance()
            XCTAssertEqual(finished, i == 5)
        }
        XCTAssertEqual(runner.phase, .result)
        XCTAssertEqual(runner.correctCount, 3)
        XCTAssertEqual(runner.missed, ["g3.u1.w1.d1.q2", "g3.u1.w1.d1.q4", "g3.u1.w1.d1.q6"])
        XCTAssertEqual(runner.stars, 1)
    }
}
