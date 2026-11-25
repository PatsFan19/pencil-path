import Foundation

// Codable mirror of the lesson JSON. The schema is documented in ios/docs/content-schema.md.
// Every type is a plain value so content can be decoded once at launch and shared freely.

struct UnitContent: Decodable, Identifiable, Hashable {
    let schemaVersion: Int
    let grade: Int
    let unit: Int
    let id: String
    let title: String
    let weeks: [Week]
}

struct Week: Decodable, Identifiable, Hashable {
    let id: String
    /// Week number within the grade, 1–32.
    let number: Int
    let theme: String
    let lessons: [Lesson]
    let writing: WritingChallenge
    /// Present only on the last week of a unit.
    let review: Lesson?
}

enum LessonKind: String, Decodable, Hashable {
    case practice, review
}

struct Lesson: Decodable, Identifiable, Hashable {
    let id: String
    let kind: LessonKind
    let title: String
    let standards: [String]
    let rule: String
    let examples: [Example]
    let questions: [Question]
}

struct Example: Decodable, Hashable {
    let ok: Bool
    let text: String
}

struct WritingChallenge: Decodable, Identifiable, Hashable {
    let id: String
    let title: String
    let standards: [String]
    let prompt: String
    let sample: String
    let plan: WritingPlan?
    /// ID of an earlier challenge this one builds on (plan → draft → final). The child's work from
    /// that challenge is copied in the first time they open this one.
    let continues: String?
    let autoChecks: [AutoCheck]
    let selfChecks: [String]
}

/// Grades 4–5: a topic sentence plus a few details, written before the draft.
struct WritingPlan: Decodable, Hashable {
    let topicPrompt: String
    let detailCount: Int
}

struct AutoCheck: Decodable, Hashable {
    enum Kind: String, Decodable, Hashable {
        case minSentences, contains, countWords, regex, minWords, minParagraphs
    }
    let label: String
    let kind: Kind
    let value: Int?
    let text: String?
    let words: [String]?
    let min: Int?
    let pattern: String?
}

struct ChoiceBlank: Decodable, Hashable {
    let options: [String]
    let answer: Int
}

struct Question: Decodable, Identifiable, Hashable {
    enum Kind: String, Decodable, Hashable {
        case mc, tap, fix, order, choose, combine
    }

    let id: String
    let type: Kind
    let prompt: String
    let why: String
    /// Lesson ID of an earlier skill when this is a spiral review question.
    let reviewOf: String?

    let sentence: String?
    let options: [String]?
    /// `mc`: the right option index.
    let answerIndex: Int?
    /// `tap`: the indexes of the right words.
    let answerIndexes: [Int]?
    /// `fix` and `combine`: accepted answers (compared after normalizing).
    let answers: [String]?
    /// `fix` and `combine`: optional ICU regex for open-ended answers. Must be anchored with ^ and $.
    let pattern: String?
    /// `order`: items in the correct order.
    let items: [String]?
    /// `choose`: one entry per `___` in `sentence`.
    let blanks: [ChoiceBlank]?
    /// `combine`: the sentences to join.
    let sentences: [String]?
    let hint: String?

    private enum CodingKeys: String, CodingKey {
        case id, type, prompt, why, reviewOf, sentence, options, answer, answers, pattern, items, blanks, sentences, hint
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        type = try c.decode(Kind.self, forKey: .type)
        prompt = try c.decode(String.self, forKey: .prompt)
        why = try c.decode(String.self, forKey: .why)
        reviewOf = try c.decodeIfPresent(String.self, forKey: .reviewOf)
        sentence = try c.decodeIfPresent(String.self, forKey: .sentence)
        options = try c.decodeIfPresent([String].self, forKey: .options)
        // "answer" is a number for mc and an array for tap.
        switch type {
        case .mc:
            answerIndex = try c.decode(Int.self, forKey: .answer)
            answerIndexes = nil
        case .tap:
            answerIndex = nil
            answerIndexes = try c.decode([Int].self, forKey: .answer)
        default:
            answerIndex = nil
            answerIndexes = nil
        }
        answers = try c.decodeIfPresent([String].self, forKey: .answers)
        pattern = try c.decodeIfPresent(String.self, forKey: .pattern)
        items = try c.decodeIfPresent([String].self, forKey: .items)
        blanks = try c.decodeIfPresent([ChoiceBlank].self, forKey: .blanks)
        sentences = try c.decodeIfPresent([String].self, forKey: .sentences)
        hint = try c.decodeIfPresent(String.self, forKey: .hint)
    }

    /// Words of a `tap` sentence. Splitting on spaces keeps punctuation attached, as in the web app.
    var tapWords: [String] {
        (sentence ?? "").split(separator: " ", omittingEmptySubsequences: true).map(String.init)
    }
}

// MARK: - Placement checks (placement-g3.json …)

/// An optional 10-question check per grade. Each question samples one unit; the first unit with a
/// missed question is the suggested place to start.
struct PlacementCheck: Decodable, Identifiable {
    static let questionCount = 10

    let schemaVersion: Int
    let grade: Int
    let id: String
    let title: String
    let items: [PlacementItem]

    /// The lowest unit with a missed question, or nil when everything was right.
    func suggestedUnit(missedQuestionIDs: [String]) -> Int? {
        items.filter { missedQuestionIDs.contains($0.question.id) }.map(\.unit).min()
    }

    /// The questions as a lesson, so the normal lesson runner and question views can play it.
    var asLesson: Lesson {
        Lesson(id: id, kind: .practice, title: title, standards: [],
               rule: "Answer 10 questions from across grade \(grade). Do your best and don't worry about mistakes. Your answers help find the best place to start.",
               examples: [], questions: items.map(\.question))
    }
}

struct PlacementItem: Decodable {
    let unit: Int
    let question: Question
}
