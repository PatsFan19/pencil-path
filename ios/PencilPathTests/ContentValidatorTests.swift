import XCTest
@testable import PencilPath

/// The content validator: every bundled lesson file must pass. Run alone with
/// `ios/scripts/validate-content.sh`.
final class ContentValidatorTests: XCTestCase {

    func testAllBundledContentIsValid() {
        let files = ContentLibrary.contentFiles(in: appBundle) + ContentLibrary.placementFiles(in: appBundle)
        XCTAssertFalse(files.isEmpty, "no content files found in the app bundle")
        let problems = ContentValidator.validate(files: files)
        XCTAssertTrue(problems.isEmpty, "Content problems:\n" + problems.joined(separator: "\n"))
    }

    func testLibraryLoadsEverythingAndBuildsThePath() {
        let library = ContentLibrary(bundle: appBundle)
        XCTAssertEqual(library.loadErrors, [])
        let steps = library.steps(grade: 3)
        // Unit 1: 4 weeks × (3 practice + 1 writing) + 1 review.
        XCTAssertGreaterThanOrEqual(steps.count, 17)
        XCTAssertEqual(steps.first?.id, "g3.u1.w1.d1")
        XCTAssertEqual(library.step(after: "g3.u1.w1.d3")?.id, "g3.u1.w1.write")
        XCTAssertEqual(library.step(after: "g3.u1.w4.write")?.id, "g3.u1.w4.review")
        XCTAssertEqual(library.lesson("g3.u1.w4.review")?.kind, .review)
    }

    // MARK: The validator catches each kind of problem

    func testCatchesMultipleChoiceAnswerOutOfRange() {
        let problems = validate(mutating: { q in q["answer"] = 9 }, questionType: "mc")
        XCTAssertTrue(problems.contains { $0.contains("out of range") }, "\(problems)")
    }

    func testCatchesTapIndexPastTheLastWord() {
        let problems = validate(mutating: { q in q["answer"] = [0, 40] }, questionType: "tap")
        XCTAssertTrue(problems.contains { $0.contains("doesn't point to a word") }, "\(problems)")
    }

    func testCatchesOrderWithTooFewItems() {
        let problems = validate(mutating: { q in q["items"] = ["One.", "Two."] }, questionType: "order")
        XCTAssertTrue(problems.contains { $0.contains("at least 3 items") }, "\(problems)")
    }

    func testCatchesMissingWhy() {
        let problems = validate(mutating: { q in q["why"] = " " }, questionType: "mc")
        XCTAssertTrue(problems.contains { $0.contains("\"why\"") }, "\(problems)")
    }

    func testCatchesWrongQuestionCount() throws {
        var unit = try loadUnit()
        var weeks = unit["weeks"] as! [[String: Any]]
        var lessons = weeks[0]["lessons"] as! [[String: Any]]
        var questions = lessons[0]["questions"] as! [[String: Any]]
        questions.removeLast()
        lessons[0]["questions"] = questions
        weeks[0]["lessons"] = lessons
        unit["weeks"] = weeks
        let problems = try validate(unit)
        XCTAssertTrue(problems.contains { $0.contains("needs exactly 6") }, "\(problems)")
    }

    func testCatchesDuplicateQuestionIDs() throws {
        let problems = validate(mutating: { q in q["id"] = "g3.u1.w1.d1.q1" }, questionType: "mc", skipFirst: true)
        XCTAssertTrue(problems.contains { $0.contains("appears twice") }, "\(problems)")
    }

    func testCatchesSchemaProblems() {
        let unknownKey = validate(mutating: { q in q["answr"] = 1 }, questionType: "mc")
        XCTAssertTrue(unknownKey.contains { $0.contains("unknown key \"answr\"") }, "\(unknownKey)")
        let badType = validate(mutating: { q in q["type"] = "essay" }, questionType: "mc")
        XCTAssertTrue(badType.contains { $0.contains("schema") || $0.contains("unknown question type") }, "\(badType)")
    }

    func testCatchesAnswerThatFailsItsOwnPattern() {
        let problems = validate(mutating: { q in
            q["answers"] = ["The bus was late today."]
            q["pattern"] = "^Nope$"
        }, questionType: "fix")
        XCTAssertTrue(problems.contains { $0.contains("doesn't match the pattern") }, "\(problems)")
        let problems2 = validate(mutating: { q in q["pattern"] = "unanchored" }, questionType: "fix")
        XCTAssertTrue(problems2.contains { $0.contains("must start with ^") }, "\(problems2)")
    }

    func testCatchesBadReviewOfLink() {
        let problems = validate(mutating: { q in q["reviewOf"] = "g3.u1.w4.d3" }, questionType: "mc")
        XCTAssertTrue(problems.contains { $0.contains("earlier lesson") }, "\(problems)")
    }

    func testCatchesChooseBlankMismatch() throws {
        var unit = try loadUnit()
        var weeks = unit["weeks"] as! [[String: Any]]
        var lessons = weeks[0]["lessons"] as! [[String: Any]]
        var questions = lessons[0]["questions"] as! [[String: Any]]
        questions[0] = ["id": "g3.u1.w1.d1.q1", "type": "choose", "prompt": "Pick.", "why": "Because.",
                        "sentence": "I went ___ the park.",
                        "blanks": [["options": ["to", "too"], "answer": 0], ["options": ["a", "b"], "answer": 5]]]
        lessons[0]["questions"] = questions
        weeks[0]["lessons"] = lessons
        unit["weeks"] = weeks
        let problems = try validate(unit)
        XCTAssertTrue(problems.contains { $0.contains("has 1 ___ but 2 blanks") }, "\(problems)")
        XCTAssertTrue(problems.contains { $0.contains("blank 2 answer is out of range") }, "\(problems)")
    }

    func testCatchesStrayAuthoringMarks() {
        let problems = validate(mutating: { q in q["sentence"] = "The girl* kicked the ball." }, questionType: "tap")
        XCTAssertTrue(problems.contains { $0.contains("stray *") }, "\(problems)")
    }

    func testCatchesBadCarryForward() throws {
        func withContinues(_ week: Int, _ target: String) throws -> [String] {
            var unit = try loadUnit()
            var weeks = unit["weeks"] as! [[String: Any]]
            var writing = weeks[week]["writing"] as! [String: Any]
            writing["continues"] = target
            weeks[week]["writing"] = writing
            unit["weeks"] = weeks
            return try validate(unit)
        }
        XCTAssertEqual(try withContinues(1, "g3.u1.w1.write"), [], "pointing back to an earlier challenge is fine")
        XCTAssertTrue(try withContinues(1, "g3.u1.w3.write").contains { $0.contains("must be an earlier writing challenge") })
        XCTAssertTrue(try withContinues(1, "g3.u1.w9.write").contains { $0.contains("must be an earlier writing challenge") })
        XCTAssertTrue(try withContinues(1, "g3.u1.w2.write").contains { $0.contains("can't point to itself") })
    }

    func testStandardCodes() {
        XCTAssertTrue(ContentValidator.isStandardCode("L.3.2a"))
        XCTAssertTrue(ContentValidator.isStandardCode("W.5.1"))
        XCTAssertFalse(ContentValidator.isStandardCode("L.6.1"))
        XCTAssertFalse(ContentValidator.isStandardCode("RL.3.1"))
    }

    // MARK: Helpers

    private func loadUnit() throws -> [String: Any] {
        let url = try XCTUnwrap(appBundle.url(forResource: "g3-u01", withExtension: "json"))
        return try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
    }

    private func validate(_ unit: [String: Any]) throws -> [String] {
        let dir = makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("g3-u01.json")
        try JSONSerialization.data(withJSONObject: unit).write(to: url)
        return ContentValidator.validate(files: [url])
    }

    /// Changes the first question of the given type in the real unit file, then validates the copy.
    private func validate(mutating change: (inout [String: Any]) -> Void, questionType: String, skipFirst: Bool = false) -> [String] {
        do {
            var unit = try loadUnit()
            var weeks = unit["weeks"] as! [[String: Any]]
            var skipped = !skipFirst
            outer: for w in weeks.indices {
                var lessons = weeks[w]["lessons"] as! [[String: Any]]
                for l in lessons.indices {
                    var questions = lessons[l]["questions"] as! [[String: Any]]
                    for q in questions.indices where questions[q]["type"] as? String == questionType {
                        if !skipped { skipped = true; continue }
                        change(&questions[q])
                        lessons[l]["questions"] = questions
                        weeks[w]["lessons"] = lessons
                        break outer
                    }
                }
            }
            unit["weeks"] = weeks
            return try validate(unit)
        } catch {
            XCTFail("\(error)")
            return []
        }
    }
}
