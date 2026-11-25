import Foundation

/// Owns the saved progress and writes it as JSON in Application Support.
/// Lesson results save right away; writing drafts save after a short pause in typing.
final class ProgressStore: ObservableObject {
    @Published private(set) var data: ProgressFile

    let fileURL: URL
    private var pendingSave: DispatchWorkItem?

    init(fileURL: URL = ProgressStore.defaultURL) {
        self.fileURL = fileURL
        self.data = ProgressStore.load(from: fileURL)
    }

    static var defaultURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("PencilPath", isDirectory: true).appendingPathComponent("progress-v1.json")
    }

    private static func load(from url: URL) -> ProgressFile {
        guard let raw = try? Data(contentsOf: url) else { return ProgressFile() }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let file = try? decoder.decode(ProgressFile.self, from: raw) { return file }
        // Keep an unreadable file instead of overwriting it, so nothing is lost for good.
        let aside = url.deletingPathExtension().appendingPathExtension("unreadable-\(Int(Date().timeIntervalSince1970)).json")
        try? FileManager.default.moveItem(at: url, to: aside)
        return ProgressFile()
    }

    // MARK: Saving

    func saveNow() {
        pendingSave?.cancel()
        pendingSave = nil
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try encoder.encode(data).write(to: fileURL, options: [.atomic])
        } catch {
            assertionFailure("Could not save progress: \(error)")
        }
    }

    private func saveSoon() {
        pendingSave?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.saveNow() }
        pendingSave = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: work)
    }

    // MARK: Profiles

    var profiles: [Profile] { data.profiles }
    var activeProfile: Profile? { data.profiles.first { $0.id == data.activeProfileID } }
    var canAddProfile: Bool { data.profiles.count < Profile.maxCount }

    @discardableResult
    func addProfile(name: String, grade: Int, avatar: String) -> Profile? {
        guard canAddProfile else { return nil }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let profile = Profile(name: trimmed.isEmpty ? "Writer" : trimmed, grade: grade, avatar: avatar)
        data.profiles.append(profile)
        data.activeProfileID = profile.id
        saveNow()
        return profile
    }

    func selectProfile(_ id: UUID?) {
        data.activeProfileID = id
        saveNow()
    }

    func updateProfile(_ id: UUID, _ change: (inout Profile) -> Void) {
        guard let i = data.profiles.firstIndex(where: { $0.id == id }) else { return }
        change(&data.profiles[i])
        saveNow()
    }

    func deleteProfile(_ id: UUID) {
        data.profiles.removeAll { $0.id == id }
        if data.activeProfileID == id { data.activeProfileID = nil }
        saveNow()
    }

    // MARK: Results

    /// Saves a finished lesson and returns the stars earned this time.
    @discardableResult
    func recordLesson(profileID: UUID, lessonID: String, correct: Int, total: Int, missed: [String], on date: Date = Date()) -> Int {
        let stars = Scoring.stars(correct: correct, total: total)
        updateProfile(profileID) { p in
            var r = p.lessons[lessonID] ?? LessonRecord(bestStars: 0, lastWrong: 0, attempts: 0, lastPlayed: date)
            r.bestStars = max(r.bestStars, stars)
            r.lastWrong = total - correct
            r.attempts += 1
            r.lastPlayed = date
            r.lastMissed = missed
            p.lessons[lessonID] = r
            Self.markActive(&p, date)
        }
        return stars
    }

    /// Saves a writing draft. `finished` marks the challenge done (and counts toward the streak).
    func saveWriting(profileID: UUID, challengeID: String, record: WritingRecord, finished: Bool = false, on date: Date = Date()) {
        guard let i = data.profiles.firstIndex(where: { $0.id == profileID }) else { return }
        var r = record
        r.updated = date
        if finished { r.done = true }
        data.profiles[i].writing[challengeID] = r
        if finished {
            Self.markActive(&data.profiles[i], date)
            saveNow()
        } else {
            saveSoon()
        }
    }

    /// Parent area: clears stars, writing, streak and placement for one writer. Name, grade and avatar stay.
    func resetProgress(profileID: UUID) {
        updateProfile(profileID) { p in
            p.lessons = [:]
            p.writing = [:]
            p.activeDays = []
            p.celebratedUnits = []
            p.startUnits = nil
        }
    }

    func setGrade(profileID: UUID, grade: Int) {
        updateProfile(profileID) { $0.grade = grade }
    }

    /// Saves a placement suggestion. Pass nil to go back to starting at Unit 1.
    func setStartUnit(profileID: UUID, grade: Int, unit: Int?) {
        updateProfile(profileID) { p in
            var units = p.startUnits ?? [:]
            units[String(grade)] = unit
            p.startUnits = units.isEmpty ? nil : units
        }
    }

    func markCelebrated(profileID: UUID, unitID: String) {
        updateProfile(profileID) { p in
            if !p.celebratedUnits.contains(unitID) { p.celebratedUnits.append(unitID) }
        }
    }

    private static func markActive(_ p: inout Profile, _ date: Date) {
        let key = DayKey.string(date)
        if !p.activeDays.contains(key) { p.activeDays.append(key) }
    }
}

extension Profile {
    func isComplete(_ step: PathStep) -> Bool {
        switch step.kind {
        case .practice, .review: return lessons[step.id] != nil
        case .writing: return writing[step.id]?.done == true
        }
    }

    func stars(_ lessonID: String) -> Int { lessons[lessonID]?.bestStars ?? 0 }

    /// The recommended next step: the first unfinished step at or after the placement start unit,
    /// falling back to any unfinished step earlier in the grade.
    func nextStep(in steps: [PathStep], grade: Int) -> PathStep? {
        let start = startUnit(grade: grade)
        return steps.first { $0.unitNumber >= start && !isComplete($0) } ?? steps.first { !isComplete($0) }
    }
}
