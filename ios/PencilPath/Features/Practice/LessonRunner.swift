import Foundation

/// State for one play-through of a lesson: rule → 6 questions → stars.
/// Only the first answer to each question counts, as in the web app.
final class LessonRunner: ObservableObject {
    enum Phase: Equatable { case rule, question, result }

    struct Feedback: Equatable {
        let correct: Bool
        let answer: String
        let why: String
    }

    let lesson: Lesson
    @Published private(set) var phase: Phase = .rule
    @Published private(set) var index = 0
    @Published private(set) var feedback: Feedback?
    private(set) var correctCount = 0
    private(set) var missed: [String] = []

    init(lesson: Lesson) { self.lesson = lesson }

    var question: Question? { lesson.questions.indices.contains(index) ? lesson.questions[index] : nil }
    var total: Int { lesson.questions.count }
    var isLastQuestion: Bool { index == total - 1 }
    var stars: Int { Scoring.stars(correct: correctCount, total: total) }

    func start() {
        phase = .question
        index = 0
        feedback = nil
        correctCount = 0
        missed = []
    }

    func submit(correct: Bool) {
        guard phase == .question, feedback == nil, let q = question else { return }
        if correct { correctCount += 1 } else { missed.append(q.id) }
        feedback = Feedback(correct: correct, answer: AnswerChecker.correctAnswerText(q), why: q.why)
    }

    /// Moves on after feedback. Returns true when the lesson just finished.
    @discardableResult
    func advance() -> Bool {
        guard feedback != nil else { return false }
        feedback = nil
        if isLastQuestion {
            phase = .result
            return true
        }
        index += 1
        return false
    }

    func restart() {
        phase = .rule
        index = 0
        feedback = nil
    }
}
