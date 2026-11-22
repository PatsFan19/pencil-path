import XCTest
@testable import PencilPath

final class WritingCheckerTests: XCTestCase {

    private func check(_ json: String) -> AutoCheck {
        try! JSONDecoder().decode(AutoCheck.self, from: Data(json.utf8))
    }

    func testSentenceCount() {
        XCTAssertEqual(WritingChecker.sentenceCount(""), 0)
        XCTAssertEqual(WritingChecker.sentenceCount("I like cats. Do you? Wow!"), 3)
        XCTAssertEqual(WritingChecker.sentenceCount("I like cats"), 1)
        XCTAssertEqual(WritingChecker.sentenceCount("Wow!!! ... Really?"), 2)
    }

    func testMinSentences() {
        let c = check(#"{"label":"3","kind":"minSentences","value":3}"#)
        XCTAssertFalse(WritingChecker.passes(c, text: "One. Two."))
        XCTAssertTrue(WritingChecker.passes(c, text: "One. Two. Three."))
    }

    func testContains() {
        let c = check(#"{"label":"?","kind":"contains","text":"?"}"#)
        XCTAssertTrue(WritingChecker.passes(c, text: "Have you fed ducks?"))
        XCTAssertFalse(WritingChecker.passes(c, text: "I fed ducks."))
    }

    func testCountWordsIsWholeWordAndCaseInsensitive() {
        let c = check(#"{"label":"order","kind":"countWords","words":["first","next","then","finally"],"min":3}"#)
        XCTAssertTrue(WritingChecker.passes(c, text: "First, wash. Next, cut. Finally, eat."))
        XCTAssertFalse(WritingChecker.passes(c, text: "Firstly, wash. Nextdoor, cut. Finally, eat."))
        let joining = check(#"{"label":"join","kind":"countWords","words":["and","but","so","because"],"min":1}"#)
        XCTAssertTrue(WritingChecker.passes(joining, text: "I ran because I was late."))
        XCTAssertFalse(WritingChecker.passes(joining, text: "Sandy is handy."), "'and' inside a word doesn't count")
    }

    func testRegex() {
        let c = check(#"{"label":"list","kind":"regex","pattern":"\\w+, \\w+"}"#)
        XCTAssertTrue(WritingChecker.passes(c, text: "I like peppers, olives, and ham."))
        XCTAssertFalse(WritingChecker.passes(c, text: "I like peppers and olives."))
    }

    func testMinWords() {
        let c = check(#"{"label":"words","kind":"minWords","value":4}"#)
        XCTAssertFalse(WritingChecker.passes(c, text: "Three short words."))
        XCTAssertTrue(WritingChecker.passes(c, text: "Now there are four."))
    }

    func testMinParagraphs() {
        let c = check(#"{"label":"paras","kind":"minParagraphs","value":3}"#)
        XCTAssertFalse(WritingChecker.passes(c, text: "One paragraph only. Still one."))
        XCTAssertTrue(WritingChecker.passes(c, text: "First paragraph.\nSecond paragraph.\nThird paragraph."))
        XCTAssertTrue(WritingChecker.passes(c, text: "First.\n\nSecond.\n\n  \nThird."), "blank lines between paragraphs are fine")
        XCTAssertEqual(WritingChecker.paragraphCount("Intro.\n\n\nBody."), 2)
    }

    func testWarnings() {
        XCTAssertEqual(WritingChecker.warnings(""), [])
        XCTAssertEqual(WritingChecker.warnings("I like dogs."), [])
        XCTAssertEqual(WritingChecker.warnings("the dog ran. it was fast."), ["2 sentences start with a small letter"])
        XCTAssertEqual(WritingChecker.warnings("Then i ran home."), ["Look for a small 'i' that should be 'I'"])
        XCTAssertEqual(WritingChecker.warnings("I think i\u{2019}m done."), ["Look for a small 'i' that should be 'I'"], "curly apostrophe")
        XCTAssertEqual(WritingChecker.warnings("I like dogs"), ["The last sentence needs an end mark"])
        XCTAssertEqual(WritingChecker.warnings("\u{201C}Stop!\u{201D}"), [], "end mark inside closing quote")
    }

    func testLetterSignatureNeedsNoEndMark() {
        XCTAssertEqual(WritingChecker.warnings("Dear Grandpa,\nThank you for the book.\nLove,\nNia"), [])
        XCTAssertEqual(WritingChecker.warnings("Dear Sam,\nSee you soon!\nYour friend,\nLeo Park"), [])
        // Without a closing line ending in a comma, a missing end mark is still flagged.
        XCTAssertEqual(WritingChecker.warnings("We went to the park\nIt was fun"), ["The last sentence needs an end mark"])
    }

    func testIsNotFooledByWordsContainingI() {
        XCTAssertEqual(WritingChecker.warnings("It is in the igloo."), [])
    }
}
