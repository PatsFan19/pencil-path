import Foundation

// Everything saved on the device. Records are keyed by content IDs (like "g3.u1.w1.d1"), so the format
// survives content edits and could later be merged across devices for iCloud sync.

struct ProgressFile: Codable, Equatable {
    static let currentVersion = 1
    var version: Int = ProgressFile.currentVersion
    var profiles: [Profile] = []
    var activeProfileID: UUID?
}

struct Profile: Codable, Identifiable, Equatable {
    static let maxCount = 6

    var id = UUID()
    var name: String
    var grade: Int
    var avatar: String
    var createdAt = Date()
    var lessons: [String: LessonRecord] = [:]
    var writing: [String: WritingRecord] = [:]
    /// Days with finished work, as yyyy-MM-dd in the device's calendar. Used for the streak.
    var activeDays: [String] = []
    /// Unit IDs already celebrated, so the celebration shows once.
    var celebratedUnits: [String] = []
    /// Suggested starting unit per grade ("3": 4), set by a placement check. Optional so older files still load.
    var startUnits: [String: Int]?

    func startUnit(grade: Int) -> Int { startUnits?[String(grade)] ?? 1 }

    var totalStars: Int { lessons.values.reduce(0) { $0 + $1.bestStars } }
}

struct LessonRecord: Codable, Equatable {
    var bestStars: Int
    /// First-try wrong answers on the latest attempt.
    var lastWrong: Int
    var attempts: Int
    var lastPlayed: Date
    /// Question IDs missed on the latest attempt (for the parent area's "needs practice").
    var lastMissed: [String] = []

    /// 1 star, or 3+ wrong on the latest try.
    var needsPractice: Bool { bestStars <= 1 || lastWrong >= 3 }
}

struct WritingRecord: Codable, Equatable {
    var text: String = ""
    var planTopic: String = ""
    var planDetails: [String] = []
    var selfChecks: [Bool] = []
    var done: Bool = false
    var updated = Date()
}

extension WritingRecord {
    /// The record to show when a writing challenge opens. Saved work always wins. Otherwise, for a
    /// challenge that continues an earlier one, the earlier plan and text are carried forward so the
    /// child keeps building on them. Self-checks and "done" start fresh. `carried` is true when work
    /// was copied over.
    static func starting(existing: WritingRecord?, earlier: WritingRecord?, detailCount: Int) -> (record: WritingRecord, carried: Bool) {
        var record: WritingRecord
        var carried = false
        if let existing {
            record = existing
        } else if let earlier, !(earlier.text.isBlank && earlier.planTopic.isBlank && earlier.planDetails.allSatisfy(\.isBlank)) {
            record = WritingRecord(text: earlier.text, planTopic: earlier.planTopic, planDetails: earlier.planDetails)
            carried = true
        } else {
            record = WritingRecord()
        }
        while record.planDetails.count < detailCount { record.planDetails.append("") }
        return (record, carried)
    }
}

enum DayKey {
    static func string(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// Consecutive active days ending today, or ending yesterday if today has no work yet.
    static func streak(activeDays: [String], today: Date = Date(), calendar: Calendar = .current) -> Int {
        let days = Set(activeDays)
        var cursor = today
        if !days.contains(string(cursor, calendar: calendar)) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor),
                  days.contains(string(yesterday, calendar: calendar)) else { return 0 }
            cursor = yesterday
        }
        var count = 0
        while days.contains(string(cursor, calendar: calendar)) {
            count += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return count
    }
}
