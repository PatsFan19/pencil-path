import SwiftUI
import XCTest
@testable import PencilPath

final class ParentAndPlacementTests: XCTestCase {
    private var dir: URL!
    private var library: ContentLibrary!

    override func setUp() {
        dir = makeTempDir()
        library = ContentLibrary(bundle: appBundle)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: dir)
    }

    private func makeStore() -> ProgressStore { ProgressStore(fileURL: dir.appendingPathComponent("p.json")) }

    // MARK: Fonts

    func testBundledFontsLoad() {
        XCTAssertNotNil(BundledFonts.body, "Andika")
        XCTAssertNotNil(BundledFonts.bodyBold, "Andika Bold")
        XCTAssertNotNil(BundledFonts.displayBold, "Grandstander Bold")
        XCTAssertNotNil(BundledFonts.displayExtraBold, "Grandstander ExtraBold")
        XCTAssertNotNil(appBundle.url(forResource: "OFL-Andika", withExtension: "txt"), "license ships with the font")
        XCTAssertNotNil(appBundle.url(forResource: "OFL-Grandstander", withExtension: "txt"), "license ships with the font")
    }

    // MARK: Wrapping layout

    func testFlowLayoutWrapsRowsAndMeasuresHeight() {
        let s = CGSize(width: 40, height: 20)
        let one = FlowLayout<EmptyView>.arrange(sizes: [s, s, s], width: 200, spacing: 10)
        XCTAssertEqual(one.points.map(\.y), [0, 0, 0], "fits on one row")
        XCTAssertEqual(one.height, 20, "no extra empty row")
        let two = FlowLayout<EmptyView>.arrange(sizes: [s, s, s], width: 100, spacing: 10)
        XCTAssertEqual(two.points, [CGPoint(x: 0, y: 0), CGPoint(x: 50, y: 0), CGPoint(x: 0, y: 30)])
        XCTAssertEqual(two.height, 50)
        let wide = FlowLayout<EmptyView>.arrange(sizes: [CGSize(width: 300, height: 20)], width: 100, spacing: 10)
        XCTAssertEqual(wide.points, [.zero], "an item wider than the row still starts at the left")
        XCTAssertEqual(FlowLayout<EmptyView>.arrange(sizes: [], width: 100, spacing: 10).height, 0)
    }

    // MARK: Parental gate

    func testGateUsesHardTeenNumbersInWords() {
        for _ in 0..<50 {
            let c = GateChallenge.random()
            XCTAssertTrue((12...19).contains(c.a) && (12...19).contains(c.b))
            XCTAssertFalse(c.question.contains(where: \.isNumber), "numbers are written as words: \(c.question)")
        }
        let c = GateChallenge(a: 14, b: 17)
        XCTAssertEqual(c.question, "What is fourteen times seventeen?")
        XCTAssertTrue(c.accepts("238"))
        XCTAssertTrue(c.accepts(" 238 "))
        XCTAssertFalse(c.accepts("237"))
        XCTAssertFalse(c.accepts(""))
    }

    // MARK: Progress report

    func testReportFindsSkillsThatNeedPractice() throws {
        let store = makeStore()
        let p = try XCTUnwrap(store.addProfile(name: "Ana", grade: 3, avatar: "sun"))
        store.recordLesson(profileID: p.id, lessonID: "g3.u1.w1.d1", correct: 6, total: 6, missed: [])
        store.recordLesson(profileID: p.id, lessonID: "g3.u1.w1.d2", correct: 2, total: 6, missed: ["a", "b", "c", "d"])  // 1 star
        store.recordLesson(profileID: p.id, lessonID: "g3.u1.w1.d3", correct: 6, total: 6, missed: [])
        store.recordLesson(profileID: p.id, lessonID: "g3.u1.w1.d3", correct: 3, total: 6, missed: ["a", "b", "c"])       // 3 stars best, but 3 wrong last time
        var w = WritingRecord(); w.text = "My weekend was fun."
        store.saveWriting(profileID: p.id, challengeID: "g3.u1.w1.write", record: w, finished: true)

        let report = ProgressReport(profile: try XCTUnwrap(store.activeProfile), library: library)
        XCTAssertEqual(report.needsPractice.map(\.lessonID), ["g3.u1.w1.d2", "g3.u1.w1.d3"])
        let g3 = try XCTUnwrap(report.grades.first { $0.grade == 3 })
        XCTAssertEqual(g3.lessonsDone, 3)
        XCTAssertEqual(g3.stars, 3 + 1 + 3)
        XCTAssertEqual(g3.writingDone, 1)
        XCTAssertEqual(g3.lessonsTotal, 8 * 13, "8 units × (12 practice days + 1 review)")

        let text = report.text()
        XCTAssertTrue(text.contains("Pencil Path progress for Ana"))
        XCTAssertTrue(text.contains("End Marks"))
        XCTAssertTrue(text.contains("Lessons finished: 3 of 104"))
    }

    func testReportPDFIsARealPDF() throws {
        let store = makeStore()
        let p = try XCTUnwrap(store.addProfile(name: "Ben", grade: 4, avatar: "moon"))
        let data = ProgressReport(profile: try XCTUnwrap(store.profiles.first { $0.id == p.id }), library: library).pdf()
        XCTAssertGreaterThan(data.count, 500)
        XCTAssertEqual(String(data: data.prefix(5), encoding: .ascii), "%PDF-")
    }

    // MARK: Parent settings

    func testResetKeepsTheWriterButClearsProgress() throws {
        let store = makeStore()
        let p = try XCTUnwrap(store.addProfile(name: "Cy", grade: 3, avatar: "sun"))
        store.recordLesson(profileID: p.id, lessonID: "g3.u1.w1.d1", correct: 6, total: 6, missed: [])
        store.setStartUnit(profileID: p.id, grade: 3, unit: 4)
        store.resetProgress(profileID: p.id)
        let after = try XCTUnwrap(store.activeProfile)
        XCTAssertEqual(after.name, "Cy")
        XCTAssertTrue(after.lessons.isEmpty)
        XCTAssertTrue(after.activeDays.isEmpty)
        XCTAssertNil(after.startUnits)
    }

    func testChangeGrade() throws {
        let store = makeStore()
        let p = try XCTUnwrap(store.addProfile(name: "Dee", grade: 3, avatar: "sun"))
        store.setGrade(profileID: p.id, grade: 5)
        XCTAssertEqual(ProgressStore(fileURL: store.fileURL).activeProfile?.grade, 5, "saved to disk")
    }

    func testOlderProgressFilesWithoutStartUnitsStillLoad() throws {
        let url = dir.appendingPathComponent("old.json")
        let id = UUID()
        let json = """
        {"version":1,"activeProfileID":"\(id)","profiles":[{"id":"\(id)","name":"Eli","grade":3,"avatar":"sun",
        "createdAt":"2026-11-01T12:00:00Z","lessons":{},"writing":{},"activeDays":[],"celebratedUnits":[]}]}
        """
        try Data(json.utf8).write(to: url)
        let store = ProgressStore(fileURL: url)
        XCTAssertEqual(store.activeProfile?.name, "Eli")
        XCTAssertEqual(store.activeProfile?.startUnit(grade: 3), 1)
    }

    // MARK: Placement

    func testEveryGradeHasAValidPlacementCheck() {
        XCTAssertEqual(library.loadErrors, [])
        for grade in ContentLibrary.supportedGrades {
            let check = library.placements[grade]
            XCTAssertNotNil(check, "grade \(grade)")
            XCTAssertEqual(check?.items.count, 10)
        }
    }

    func testPlacementSuggestsTheFirstUnitWithAMiss() throws {
        let check = try XCTUnwrap(library.placements[3])
        let unit5 = check.items.first { $0.unit == 5 }!.question.id
        let unit7 = check.items.first { $0.unit == 7 }!.question.id
        XCTAssertEqual(check.suggestedUnit(missedQuestionIDs: [unit7, unit5]), 5)
        XCTAssertNil(check.suggestedUnit(missedQuestionIDs: []), "all right means no suggestion")
    }

    func testNextStepStartsAtThePlacementUnit() throws {
        let store = makeStore()
        let p = try XCTUnwrap(store.addProfile(name: "Fay", grade: 3, avatar: "sun"))
        let steps = library.steps(grade: 3)
        XCTAssertEqual(store.activeProfile?.nextStep(in: steps, grade: 3)?.id, "g3.u1.w1.d1")
        store.setStartUnit(profileID: p.id, grade: 3, unit: 4)
        XCTAssertEqual(store.activeProfile?.nextStep(in: steps, grade: 3)?.id, "g3.u4.w1.d1")
    }

    func testValidatorCatchesBadPlacementFiles() throws {
        let url = try XCTUnwrap(appBundle.url(forResource: "placement-g3", withExtension: "json"))
        var json = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
        var items = json["items"] as! [[String: Any]]
        items.removeLast()                    // only 9 questions, and unit 8 is missing
        items[0]["unit"] = 9
        json["items"] = items
        let bad = dir.appendingPathComponent("placement-g3.json")
        try JSONSerialization.data(withJSONObject: json).write(to: bad)
        let problems = ContentValidator.validate(files: [bad])
        XCTAssertTrue(problems.contains { $0.contains("needs 10") }, "\(problems)")
        XCTAssertTrue(problems.contains { $0.contains("unit from 1 to 8") }, "\(problems)")
    }
}
