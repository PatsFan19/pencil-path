import XCTest
@testable import PencilPath

final class ProgressStoreTests: XCTestCase {
    private var dir: URL!
    private var fileURL: URL { dir.appendingPathComponent("progress-v1.json") }

    override func setUp() {
        dir = makeTempDir()
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: dir)
    }

    func testStartsEmptyWithoutAFile() {
        let store = ProgressStore(fileURL: fileURL)
        XCTAssertTrue(store.profiles.isEmpty)
        XCTAssertNil(store.activeProfile)
    }

    func testSaveAndLoadRoundTrip() throws {
        let store = ProgressStore(fileURL: fileURL)
        let p = try XCTUnwrap(store.addProfile(name: "  Ava ", grade: 4, avatar: "turtle"))
        store.recordLesson(profileID: p.id, lessonID: "g3.u1.w1.d1", correct: 5, total: 6, missed: ["g3.u1.w1.d1.q2"])
        var draft = WritingRecord()
        draft.text = "I went to the park."
        draft.selfChecks = [true, false]
        store.saveWriting(profileID: p.id, challengeID: "g3.u1.w1.write", record: draft, finished: true)

        let reloaded = ProgressStore(fileURL: fileURL)
        // ISO 8601 dates keep whole seconds, so compare everything else exactly and dates to the second.
        XCTAssertEqual(reloaded.data.profiles.map(\.id), store.data.profiles.map(\.id))
        XCTAssertEqual(reloaded.data.activeProfileID, store.data.activeProfileID)
        let played = try XCTUnwrap(store.activeProfile?.lessons["g3.u1.w1.d1"]?.lastPlayed)
        let playedReloaded = try XCTUnwrap(reloaded.activeProfile?.lessons["g3.u1.w1.d1"]?.lastPlayed)
        XCTAssertEqual(played.timeIntervalSince1970, playedReloaded.timeIntervalSince1970, accuracy: 1)
        XCTAssertEqual(reloaded.activeProfile?.activeDays, store.activeProfile?.activeDays)
        let loaded = try XCTUnwrap(reloaded.activeProfile)
        XCTAssertEqual(loaded.name, "Ava")
        XCTAssertEqual(loaded.grade, 4)
        XCTAssertEqual(loaded.lessons["g3.u1.w1.d1"]?.bestStars, 2)
        XCTAssertEqual(loaded.lessons["g3.u1.w1.d1"]?.lastMissed, ["g3.u1.w1.d1.q2"])
        XCTAssertEqual(loaded.writing["g3.u1.w1.write"]?.text, "I went to the park.")
        XCTAssertEqual(loaded.writing["g3.u1.w1.write"]?.done, true)
    }

    func testDraftsSaveAfterAPause() throws {
        let store = ProgressStore(fileURL: fileURL)
        let p = try XCTUnwrap(store.addProfile(name: "Ben", grade: 3, avatar: "sun"))
        var draft = WritingRecord()
        draft.text = "Half a sente"
        store.saveWriting(profileID: p.id, challengeID: "w", record: draft)
        let saved = expectation(description: "debounced save")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { saved.fulfill() }
        wait(for: [saved], timeout: 3)
        XCTAssertEqual(ProgressStore(fileURL: fileURL).activeProfile?.writing["w"]?.text, "Half a sente")
    }

    func testBestStarsAreKeptAndAttemptsCount() throws {
        let store = ProgressStore(fileURL: fileURL)
        let p = try XCTUnwrap(store.addProfile(name: "Cy", grade: 3, avatar: "sun"))
        XCTAssertEqual(store.recordLesson(profileID: p.id, lessonID: "L", correct: 6, total: 6, missed: []), 3)
        XCTAssertEqual(store.recordLesson(profileID: p.id, lessonID: "L", correct: 2, total: 6, missed: ["a", "b", "c", "d"]), 1)
        let r = try XCTUnwrap(store.activeProfile?.lessons["L"])
        XCTAssertEqual(r.bestStars, 3)
        XCTAssertEqual(r.lastWrong, 4)
        XCTAssertEqual(r.attempts, 2)
        XCTAssertTrue(r.needsPractice, "3+ wrong on the latest try")
    }

    func testAtMostSixProfiles() {
        let store = ProgressStore(fileURL: fileURL)
        for i in 0..<6 { XCTAssertNotNil(store.addProfile(name: "Kid \(i)", grade: 3, avatar: "sun")) }
        XCTAssertFalse(store.canAddProfile)
        XCTAssertNil(store.addProfile(name: "Seventh", grade: 3, avatar: "sun"))
        XCTAssertEqual(store.profiles.count, 6)
    }

    func testDeleteProfileClearsActive() throws {
        let store = ProgressStore(fileURL: fileURL)
        let p = try XCTUnwrap(store.addProfile(name: "Dee", grade: 5, avatar: "moon"))
        store.deleteProfile(p.id)
        XCTAssertNil(store.activeProfile)
        XCTAssertTrue(ProgressStore(fileURL: fileURL).profiles.isEmpty)
    }

    func testUnreadableFileIsKeptAsideNotOverwritten() throws {
        try Data("not json".utf8).write(to: fileURL)
        let store = ProgressStore(fileURL: fileURL)
        XCTAssertTrue(store.profiles.isEmpty)
        let names = try FileManager.default.contentsOfDirectory(atPath: dir.path)
        XCTAssertTrue(names.contains { $0.contains("unreadable") }, "got \(names)")
    }

    // MARK: Carry-forward (plan → draft → final)

    func testCarryForwardCopiesEarlierPlanAndText() {
        var earlier = WritingRecord(text: "My draft.", planTopic: "Gardens help schools.", planDetails: ["Food", "Shade"])
        earlier.selfChecks = [true, true]
        earlier.done = true
        let start = WritingRecord.starting(existing: nil, earlier: earlier, detailCount: 3)
        XCTAssertTrue(start.carried)
        XCTAssertEqual(start.record.text, "My draft.")
        XCTAssertEqual(start.record.planTopic, "Gardens help schools.")
        XCTAssertEqual(start.record.planDetails, ["Food", "Shade", ""], "padded to the plan's detail count")
        XCTAssertEqual(start.record.selfChecks, [], "self-checks start fresh")
        XCTAssertFalse(start.record.done, "the new challenge isn't finished yet")
    }

    func testSavedWorkIsNeverReplacedByCarryForward() {
        let mine = WritingRecord(text: "I already started this one.")
        let earlier = WritingRecord(text: "Older draft.", planTopic: "Topic")
        let start = WritingRecord.starting(existing: mine, earlier: earlier, detailCount: 3)
        XCTAssertFalse(start.carried)
        XCTAssertEqual(start.record.text, "I already started this one.")
    }

    func testNothingToCarryStartsEmpty() {
        let blank = WritingRecord(text: "  ", planTopic: "", planDetails: ["", ""])
        for earlier in [nil, blank] {
            let start = WritingRecord.starting(existing: nil, earlier: earlier, detailCount: 3)
            XCTAssertFalse(start.carried)
            XCTAssertEqual(start.record.text, "")
            XCTAssertEqual(start.record.planDetails, ["", "", ""])
        }
    }

    func testStreak() {
        let cal = Calendar(identifier: .gregorian)
        let today = cal.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: 12))!
        func day(_ offset: Int) -> String { DayKey.string(cal.date(byAdding: .day, value: offset, to: today)!, calendar: cal) }

        XCTAssertEqual(DayKey.streak(activeDays: [], today: today, calendar: cal), 0)
        XCTAssertEqual(DayKey.streak(activeDays: [day(0), day(-1), day(-2)], today: today, calendar: cal), 3)
        XCTAssertEqual(DayKey.streak(activeDays: [day(-1), day(-2)], today: today, calendar: cal), 2, "today not done yet")
        XCTAssertEqual(DayKey.streak(activeDays: [day(0), day(-2)], today: today, calendar: cal), 1, "gap breaks it")
        XCTAssertEqual(DayKey.streak(activeDays: [day(-2)], today: today, calendar: cal), 0)
    }
}
