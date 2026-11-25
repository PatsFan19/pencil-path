import Foundation

/// One stop on a grade's recommended path: a practice day, the writing challenge, or a unit review.
struct PathStep: Identifiable, Hashable {
    enum Kind: Hashable { case practice, writing, review }

    let kind: Kind
    /// The lesson or writing challenge ID.
    let id: String
    let grade: Int
    let unitID: String
    let unitNumber: Int
    let weekID: String
    let weekNumber: Int
    /// 1–3 for practice, 4 for writing, 5 for the review.
    let day: Int
    let title: String

    var dayLabel: String {
        switch kind {
        case .practice: return "Day \(day)"
        case .writing: return "Day 4 · Write"
        case .review: return "Unit Review"
        }
    }
}

/// Loads every bundled content file (named like `g3-u01.json`) once and answers lookups.
final class ContentLibrary: ObservableObject {
    static let supportedGrades = [3, 4, 5]

    let units: [UnitContent]
    /// Files that failed to decode, with the reason. Empty in a healthy build; the validator test checks it.
    let loadErrors: [String]

    /// Placement checks by grade.
    private(set) var placements: [Int: PlacementCheck] = [:]

    private var lessonsByID: [String: Lesson] = [:]
    private var writingByID: [String: WritingChallenge] = [:]
    private var stepsByGrade: [Int: [PathStep]] = [:]

    init(bundle: Bundle = .main) {
        var loaded: [UnitContent] = []
        var errors: [String] = []
        for url in ContentLibrary.contentFiles(in: bundle) {
            do {
                loaded.append(try JSONDecoder().decode(UnitContent.self, from: Data(contentsOf: url)))
            } catch {
                errors.append("\(url.lastPathComponent): \(error)")
            }
        }
        units = loaded.sorted { ($0.grade, $0.unit) < ($1.grade, $1.unit) }
        var placementErrors: [String] = []
        for url in ContentLibrary.placementFiles(in: bundle) {
            do {
                let check = try JSONDecoder().decode(PlacementCheck.self, from: Data(contentsOf: url))
                placements[check.grade] = check
            } catch {
                placementErrors.append("\(url.lastPathComponent): \(error)")
            }
        }
        loadErrors = errors + placementErrors
        index()
    }

    static func contentFiles(in bundle: Bundle) -> [URL] {
        (bundle.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? [])
            .filter { $0.lastPathComponent.range(of: "^g[0-9]+-u[0-9]+\\.json$", options: .regularExpression) != nil }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    static func placementFiles(in bundle: Bundle) -> [URL] {
        (bundle.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? [])
            .filter { $0.lastPathComponent.hasPrefix("placement-g") }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private func index() {
        for unit in units {
            var steps = stepsByGrade[unit.grade] ?? []
            for week in unit.weeks {
                func step(_ kind: PathStep.Kind, _ id: String, _ day: Int, _ title: String) -> PathStep {
                    PathStep(kind: kind, id: id, grade: unit.grade, unitID: unit.id, unitNumber: unit.unit,
                             weekID: week.id, weekNumber: week.number, day: day, title: title)
                }
                for (i, lesson) in week.lessons.enumerated() {
                    lessonsByID[lesson.id] = lesson
                    steps.append(step(.practice, lesson.id, i + 1, lesson.title))
                }
                writingByID[week.writing.id] = week.writing
                steps.append(step(.writing, week.writing.id, 4, week.writing.title))
                if let review = week.review {
                    lessonsByID[review.id] = review
                    steps.append(step(.review, review.id, 5, review.title))
                }
            }
            stepsByGrade[unit.grade] = steps
        }
    }

    func units(grade: Int) -> [UnitContent] { units.filter { $0.grade == grade } }
    func steps(grade: Int) -> [PathStep] { stepsByGrade[grade] ?? [] }
    func lesson(_ id: String) -> Lesson? { lessonsByID[id] }
    func writing(_ id: String) -> WritingChallenge? { writingByID[id] }

    func step(_ id: String) -> PathStep? {
        for steps in stepsByGrade.values { if let s = steps.first(where: { $0.id == id }) { return s } }
        return nil
    }

    func step(after id: String) -> PathStep? {
        guard let current = step(id) else { return nil }
        let steps = self.steps(grade: current.grade)
        guard let i = steps.firstIndex(of: current), i + 1 < steps.count else { return nil }
        return steps[i + 1]
    }

    func steps(unitID: String) -> [PathStep] {
        units.first { $0.id == unitID }.map { steps(grade: $0.grade).filter { $0.unitID == unitID } } ?? []
    }
}
