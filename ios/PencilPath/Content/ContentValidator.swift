import Foundation

/// Checks content files against the schema and the curriculum rules. Run by ContentValidatorTests
/// (and `ios/scripts/validate-content.sh`). Returns human-readable problems; empty means valid.
enum ContentValidator {

    static let questionsPerLesson = 6
    static let lessonsPerWeek = 3
    static let weeksPerUnit = 4

    // Keys allowed at each level. Unknown keys usually mean a typo, so they are reported.
    private static let unitKeys: Set<String> = ["schemaVersion", "grade", "unit", "id", "title", "weeks"]
    private static let weekKeys: Set<String> = ["id", "number", "theme", "lessons", "writing", "review"]
    private static let lessonKeys: Set<String> = ["id", "kind", "title", "standards", "rule", "examples", "questions"]
    private static let exampleKeys: Set<String> = ["ok", "text"]
    private static let writingKeys: Set<String> = ["id", "title", "standards", "prompt", "sample", "plan", "continues", "autoChecks", "selfChecks"]
    private static let planKeys: Set<String> = ["topicPrompt", "detailCount"]
    private static let autoCheckKeys: Set<String> = ["label", "kind", "value", "text", "words", "min", "pattern"]
    private static let blankKeys: Set<String> = ["options", "answer"]
    private static let questionKeys: [Question.Kind: Set<String>] = {
        let base: Set<String> = ["id", "type", "prompt", "why", "reviewOf"]
        return [
            .mc: base.union(["sentence", "options", "answer"]),
            .tap: base.union(["sentence", "answer"]),
            .fix: base.union(["sentence", "answers", "pattern"]),
            .order: base.union(["items"]),
            .choose: base.union(["sentence", "blanks"]),
            .combine: base.union(["sentences", "hint", "answers", "pattern"]),
        ]
    }()

    /// Validates a set of files together, so duplicate IDs and `reviewOf` links are checked across files.
    static func validate(files: [URL]) -> [String] {
        var problems: [String] = []
        var units: [(String, UnitContent)] = []
        for url in files {
            let name = url.lastPathComponent
            guard let data = try? Data(contentsOf: url) else { problems.append("\(name): can't read file"); continue }
            if name.hasPrefix("placement-") {
                problems += validatePlacement(data: data, file: name)
                continue
            }
            problems += checkKeys(data: data, file: name)
            do {
                units.append((name, try JSONDecoder().decode(UnitContent.self, from: data)))
            } catch {
                problems.append("\(name): doesn't match the schema: \(describe(error))")
            }
        }
        problems += validate(units: units)
        return problems
    }

    static func validate(units: [(file: String, unit: UnitContent)]) -> [String] {
        var problems: [String] = []
        var seen: [String: String] = [:]          // id -> file
        var lessonOrder: [String: Int] = [:]      // lesson id -> position in its grade's path
        var reviewLinks: [(file: String, question: String, target: String, position: Int)] = []
        var writingSeen: [String: Int] = [:]      // writing id -> grade, in path order

        func claim(_ id: String, _ file: String) {
            if let other = seen[id] { problems.append("\(file): ID \(id) appears twice (also in \(other))") }
            seen[id] = file
        }

        for (file, u) in units.sorted(by: { ($0.unit.grade, $0.unit.unit) < ($1.unit.grade, $1.unit.unit) }) {
            func bad(_ where_: String, _ msg: String) { problems.append("\(file): \(where_): \(msg)") }

            if u.schemaVersion != 1 { bad(u.id, "schemaVersion must be 1") }
            if !ContentLibrary.supportedGrades.contains(u.grade) { bad(u.id, "grade must be 3, 4 or 5") }
            if !(1...8).contains(u.unit) { bad(u.id, "unit must be 1–8") }
            if u.id != "g\(u.grade).u\(u.unit)" { bad(u.id, "unit id should be g\(u.grade).u\(u.unit)") }
            let expectedFile = String(format: "g%d-u%02d.json", u.grade, u.unit)
            if file != expectedFile { bad(u.id, "file should be named \(expectedFile)") }
            if u.title.isBlank { bad(u.id, "title is empty") }
            claim(u.id, file)
            if u.weeks.count != weeksPerUnit { bad(u.id, "has \(u.weeks.count) weeks, needs \(weeksPerUnit)") }

            for (wi, w) in u.weeks.enumerated() {
                let expectedNumber = (u.unit - 1) * weeksPerUnit + wi + 1
                if w.number != expectedNumber { bad(w.id, "week number should be \(expectedNumber)") }
                if w.id != "\(u.id).w\(wi + 1)" { bad(w.id, "week id should be \(u.id).w\(wi + 1)") }
                if w.theme.isBlank { bad(w.id, "theme is empty") }
                claim(w.id, file)

                if w.lessons.count != lessonsPerWeek { bad(w.id, "has \(w.lessons.count) practice days, needs \(lessonsPerWeek)") }
                var lessons = w.lessons
                let isLastWeek = wi == weeksPerUnit - 1
                if isLastWeek && w.review == nil { bad(w.id, "the last week of a unit needs a unit review") }
                if !isLastWeek && w.review != nil { bad(w.id, "only the last week of a unit has a review") }
                if let r = w.review {
                    if r.kind != .review { bad(r.id, "review lesson must have kind \"review\"") }
                    if r.id != "\(w.id).review" { bad(r.id, "review id should be \(w.id).review") }
                    lessons.append(r)
                }
                for (li, l) in w.lessons.enumerated() {
                    if l.kind != .practice { bad(l.id, "practice day must have kind \"practice\"") }
                    if l.id != "\(w.id).d\(li + 1)" { bad(l.id, "lesson id should be \(w.id).d\(li + 1)") }
                }

                for l in lessons {
                    claim(l.id, file)
                    lessonOrder[l.id] = lessonOrder.count
                    problems += validate(lesson: l, file: file)
                    for q in l.questions {
                        claim(q.id, file)
                        if let target = q.reviewOf {
                            reviewLinks.append((file, q.id, target, lessonOrder[l.id] ?? 0))
                        }
                    }
                }

                claim(w.writing.id, file)
                problems += validate(writing: w.writing, weekID: w.id, grade: u.grade, file: file)
                // Carry-forward must point back to an earlier challenge in the same grade.
                if let earlier = w.writing.continues {
                    if earlier == w.writing.id {
                        bad(w.writing.id, "continues can't point to itself")
                    } else if !(writingSeen[earlier].map { $0 == u.grade } ?? false) {
                        bad(w.writing.id, "continues \(earlier) must be an earlier writing challenge in grade \(u.grade)")
                    }
                }
                writingSeen[w.writing.id] = u.grade
            }
        }

        for link in reviewLinks {
            guard let targetPosition = lessonOrder[link.target] else {
                problems.append("\(link.file): \(link.question): reviewOf \(link.target) is not a lesson")
                continue
            }
            if targetPosition >= link.position {
                problems.append("\(link.file): \(link.question): reviewOf \(link.target) must point to an earlier lesson")
            }
        }
        return problems
    }

    static func validate(lesson l: Lesson, file: String) -> [String] {
        var problems: [String] = []
        func bad(_ where_: String, _ msg: String) { problems.append("\(file): \(where_): \(msg)") }

        if l.title.isBlank { bad(l.id, "title is empty") }
        if l.rule.isBlank { bad(l.id, "rule is empty") }
        if l.examples.isEmpty { bad(l.id, "needs at least one example") }
        if l.examples.contains(where: { $0.text.isBlank }) { bad(l.id, "an example is empty") }
        if l.standards.isEmpty { bad(l.id, "needs at least one standard code") }
        for s in l.standards where !isStandardCode(s) { bad(l.id, "\"\(s)\" is not a standard code like L.3.2a") }
        if l.questions.count != questionsPerLesson { bad(l.id, "has \(l.questions.count) questions, needs exactly \(questionsPerLesson)") }
        problems += validate(questions: l.questions, ownerID: l.id, file: file)
        return problems
    }

    /// Checks shared by lessons and placement checks: IDs, prompts, "why" text and each type's answer data.
    static func validate(questions: [Question], ownerID: String, file: String) -> [String] {
        var problems: [String] = []
        func bad(_ where_: String, _ msg: String) { problems.append("\(file): \(where_): \(msg)") }

        for (qi, q) in questions.enumerated() {
            let at = q.id
            if q.id != "\(ownerID).q\(qi + 1)" { bad(at, "question id should be \(ownerID).q\(qi + 1)") }
            if q.prompt.isBlank { bad(at, "prompt is empty") }
            if q.why.isBlank { bad(at, "needs a \"why\" explanation") }
            // Leftover authoring marks (like *word* for tap answers) must never reach a child's screen.
            let shown = [q.prompt, q.why, q.sentence ?? "", q.hint ?? ""] + (q.options ?? []) + (q.items ?? [])
                + (q.answers ?? []) + (q.sentences ?? []) + (q.blanks ?? []).flatMap(\.options)
            if shown.contains(where: { $0.contains("*") }) { bad(at, "has a stray * in its text") }

            switch q.type {
            case .mc:
                let options = q.options ?? []
                if options.count < 2 { bad(at, "mc needs at least 2 options") }
                if Set(options).count != options.count { bad(at, "mc options repeat") }
                if let a = q.answerIndex, !options.indices.contains(a) { bad(at, "mc answer \(a) is out of range (0–\(options.count - 1))") }
            case .tap:
                let words = q.tapWords
                let answer = q.answerIndexes ?? []
                if words.isEmpty { bad(at, "tap needs a sentence") }
                if answer.isEmpty { bad(at, "tap needs at least one answer index") }
                if Set(answer).count != answer.count { bad(at, "tap answer indexes repeat") }
                for i in answer where !words.indices.contains(i) { bad(at, "tap index \(i) doesn't point to a word (sentence has \(words.count))") }
            case .fix:
                if (q.sentence ?? "").isBlank { bad(at, "fix needs a starting sentence") }
                problems += typedAnswerProblems(q, at: at, file: file)
                if let s = q.sentence, (q.answers ?? []).contains(where: { AnswerChecker.normalize($0) == AnswerChecker.normalize(s) }) {
                    bad(at, "fix starting sentence is already a correct answer")
                }
            case .combine:
                if (q.sentences ?? []).count < 2 { bad(at, "combine needs at least 2 sentences") }
                problems += typedAnswerProblems(q, at: at, file: file)
            case .order:
                let items = q.items ?? []
                if items.count < 3 { bad(at, "order needs at least 3 items") }
                if Set(items).count != items.count { bad(at, "order items repeat") }
            case .choose:
                let blanks = q.blanks ?? []
                let slots = (q.sentence ?? "").components(separatedBy: "___").count - 1
                if blanks.isEmpty || blanks.count > 3 { bad(at, "choose needs 1–3 blanks") }
                if slots != blanks.count { bad(at, "choose sentence has \(slots) ___ but \(blanks.count) blanks") }
                for (bi, b) in blanks.enumerated() {
                    if b.options.count < 2 { bad(at, "choose blank \(bi + 1) needs at least 2 options") }
                    if !b.options.indices.contains(b.answer) { bad(at, "choose blank \(bi + 1) answer is out of range") }
                }
            }
        }
        return problems
    }

    private static func typedAnswerProblems(_ q: Question, at: String, file: String) -> [String] {
        var problems: [String] = []
        let answers = q.answers ?? []
        if answers.isEmpty || answers.contains(where: { $0.isBlank }) {
            problems.append("\(file): \(at): needs at least one non-empty answer")
        }
        if let p = q.pattern {
            if (try? NSRegularExpression(pattern: p)) == nil {
                problems.append("\(file): \(at): pattern is not a valid regular expression")
            } else if !p.hasPrefix("^") || !p.hasSuffix("$") {
                problems.append("\(file): \(at): pattern must start with ^ and end with $")
            } else {
                // A pattern that rejects the listed answers is almost certainly a typo in the pattern.
                for a in answers where !AnswerChecker.checkTyped(input: a, answers: [], pattern: p) {
                    problems.append("\(file): \(at): answer \"\(a)\" doesn't match the pattern")
                }
            }
        }
        return problems
    }

    static func validate(writing w: WritingChallenge, weekID: String, grade: Int, file: String) -> [String] {
        var problems: [String] = []
        func bad(_ msg: String) { problems.append("\(file): \(w.id): \(msg)") }

        if w.id != "\(weekID).write" { bad("writing id should be \(weekID).write") }
        if w.title.isBlank { bad("title is empty") }
        if w.prompt.isBlank { bad("prompt is empty") }
        if w.sample.isBlank { bad("sample answer is empty") }
        if w.selfChecks.isEmpty { bad("needs a self-check list") }
        if w.autoChecks.isEmpty { bad("needs at least one automatic check") }
        if w.standards.isEmpty { bad("needs at least one standard code") }
        for s in w.standards where !isStandardCode(s) { bad("\"\(s)\" is not a standard code") }
        if grade >= 4 && w.plan == nil { bad("grades 4–5 writing needs a plan step") }
        if let p = w.plan, p.topicPrompt.isBlank || !(1...5).contains(p.detailCount) { bad("plan needs a topic prompt and 1–5 details") }

        for c in w.autoChecks {
            if c.label.isBlank { bad("an automatic check has no label") }
            switch c.kind {
            case .minSentences, .minWords, .minParagraphs: if (c.value ?? 0) < 1 { bad("\(c.kind.rawValue) check needs a value of 1 or more") }
            case .contains: if (c.text ?? "").isEmpty { bad("contains check needs text") }
            case .countWords: if (c.words ?? []).isEmpty || (c.min ?? 0) < 1 { bad("countWords check needs words and min") }
            case .regex:
                if (try? NSRegularExpression(pattern: c.pattern ?? "")) == nil || (c.pattern ?? "").isEmpty { bad("regex check has a bad pattern") }
            }
        }
        // The sample is a model for kids: it should pass its own checks and trigger no warnings.
        for c in w.autoChecks where !WritingChecker.passes(c, text: w.sample) {
            bad("sample doesn't pass the check \"\(c.label)\"")
        }
        for warning in WritingChecker.warnings(w.sample) {
            bad("sample triggers the warning \"\(warning)\"")
        }
        return problems
    }

    /// A placement check: 10 questions, each tagged with the unit (1–8) it samples, in unit order.
    static func validatePlacement(data: Data, file: String) -> [String] {
        let check: PlacementCheck
        do {
            check = try JSONDecoder().decode(PlacementCheck.self, from: data)
        } catch {
            return ["\(file): doesn't match the placement schema: \(describe(error))"]
        }
        var problems: [String] = []
        func bad(_ msg: String) { problems.append("\(file): \(check.id): \(msg)") }
        if check.schemaVersion != 1 { bad("schemaVersion must be 1") }
        if !ContentLibrary.supportedGrades.contains(check.grade) { bad("grade must be 3, 4 or 5") }
        if check.id != "p\(check.grade)" { bad("id should be p\(check.grade)") }
        if file != "placement-g\(check.grade).json" { bad("file should be named placement-g\(check.grade).json") }
        if check.title.isBlank { bad("title is empty") }
        if check.items.count != PlacementCheck.questionCount { bad("has \(check.items.count) questions, needs \(PlacementCheck.questionCount)") }
        let units = check.items.map(\.unit)
        if units.contains(where: { !(1...8).contains($0) }) { bad("every item needs a unit from 1 to 8") }
        if units != units.sorted() { bad("items should go in unit order") }
        if Set(units) != Set(1...8) { bad("every unit 1–8 needs at least one question") }
        problems += validate(questions: check.items.map(\.question), ownerID: check.id, file: file)
        return problems
    }

    static func isStandardCode(_ s: String) -> Bool {
        s.range(of: "^(L|W)\\.[345]\\.[0-9]+[a-z]?$", options: .regularExpression) != nil
    }

    // MARK: - Unknown-key check on the raw JSON

    private static func checkKeys(data: Data, file: String) -> [String] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return ["\(file): is not a JSON object"]
        }
        var problems: [String] = []
        func check(_ obj: [String: Any], _ allowed: Set<String>, _ path: String) {
            for key in obj.keys where !allowed.contains(key) { problems.append("\(file): \(path): unknown key \"\(key)\"") }
        }
        func checkLesson(_ l: [String: Any], _ path: String) {
            check(l, lessonKeys, path)
            for e in l["examples"] as? [[String: Any]] ?? [] { check(e, exampleKeys, "\(path) example") }
            for q in l["questions"] as? [[String: Any]] ?? [] {
                let qPath = q["id"] as? String ?? path
                guard let type = (q["type"] as? String).flatMap(Question.Kind.init(rawValue:)) else {
                    problems.append("\(file): \(qPath): unknown question type \"\(q["type"] ?? "")\""); continue
                }
                check(q, questionKeys[type] ?? [], qPath)
                for b in q["blanks"] as? [[String: Any]] ?? [] { check(b, blankKeys, "\(qPath) blank") }
            }
        }
        check(root, unitKeys, root["id"] as? String ?? "unit")
        for w in root["weeks"] as? [[String: Any]] ?? [] {
            let wPath = w["id"] as? String ?? "week"
            check(w, weekKeys, wPath)
            for l in w["lessons"] as? [[String: Any]] ?? [] { checkLesson(l, l["id"] as? String ?? wPath) }
            if let r = w["review"] as? [String: Any] { checkLesson(r, r["id"] as? String ?? wPath) }
            if let wr = w["writing"] as? [String: Any] {
                check(wr, writingKeys, "\(wPath).write")
                if let p = wr["plan"] as? [String: Any] { check(p, planKeys, "\(wPath).write plan") }
                for c in wr["autoChecks"] as? [[String: Any]] ?? [] { check(c, autoCheckKeys, "\(wPath).write check") }
            }
        }
        return problems
    }

    private static func describe(_ error: Error) -> String {
        guard let e = error as? DecodingError else { return "\(error)" }
        func path(_ c: DecodingError.Context) -> String {
            c.codingPath.map { $0.intValue.map { "[\($0)]" } ?? ".\($0.stringValue)" }.joined()
        }
        switch e {
        case .keyNotFound(let k, let c): return "missing \"\(k.stringValue)\" at \(path(c))"
        case .typeMismatch(_, let c), .valueNotFound(_, let c), .dataCorrupted(let c): return "\(c.debugDescription) at \(path(c))"
        @unknown default: return "\(e)"
        }
    }
}

extension String {
    var isBlank: Bool { trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}
