import SwiftUI
import UIKit

/// Rule → questions → stars, all on notebook paper.
struct LessonFlowView: View {
    let step: PathStep
    let profileID: UUID
    let nextTitle: String?
    let onFinished: () -> Void
    let onNext: () -> Void

    @EnvironmentObject private var store: ProgressStore
    @Environment(\.presentationMode) private var presentationMode
    @StateObject private var runner: LessonRunner

    init(lesson: Lesson, step: PathStep, profileID: UUID, nextTitle: String?,
         onFinished: @escaping () -> Void, onNext: @escaping () -> Void) {
        self.step = step
        self.profileID = profileID
        self.nextTitle = nextTitle
        self.onFinished = onFinished
        self.onNext = onNext
        _runner = StateObject(wrappedValue: LessonRunner(lesson: lesson))
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                Color.clear.frame(height: 0).id("top")
                Group {
                    switch runner.phase {
                    case .rule: ruleCard
                    case .question: questionCard
                    case .result: resultCard
                    }
                }
                .padding(16)
                .readableWidth()
            }
            .onChange(of: runner.index) { _ in proxy.scrollTo("top", anchor: .top) }
            .onChange(of: runner.phase) { _ in proxy.scrollTo("top", anchor: .top) }
        }
        .background(Theme.background.ignoresSafeArea())
    }

    // MARK: Rule

    private var ruleCard: some View {
        let lesson = runner.lesson
        return NotebookPaper {
            Text(lesson.kind == .review ? lesson.title : "Week \(step.weekNumber), Day \(step.day): \(lesson.title)")
                .font(Theme.font(.title2, weight: .heavy))
                .foregroundColor(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            Eyebrow(lesson.kind == .review ? "How it works" : "Today's rule")
            Text(lesson.rule)
                .font(Theme.font(.title3))
                .foregroundColor(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(lesson.examples.enumerated()), id: \.offset) { _, ex in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(ex.ok ? "YES" : "NO")
                            .font(Theme.font(.subheadline, weight: .heavy))
                            .foregroundColor(ex.ok ? Theme.good : Theme.bad)
                            .frame(minWidth: 44, alignment: .leading)
                        Text(ex.text)
                            .font(Theme.font(.title3))
                            .foregroundColor(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(ex.ok ? "Correct" : "Not correct") example: \(ex.text)")
                }
            }
            ReadToMeButton(text: lesson.rule)
            Button("Start the \(runner.total) questions") { runner.start() }
                .buttonStyle(PencilButtonStyle())
                .accessibilityIdentifier("startQuestions")
        }
        .popIn()
    }

    // MARK: Questions

    @ViewBuilder private var questionCard: some View {
        if let q = runner.question {
            NotebookPaper {
                HStack(alignment: .center) {
                    Text(runner.lesson.title)
                        .font(Theme.font(.title3, weight: .heavy))
                        .foregroundColor(Theme.ink)
                    Spacer()
                    ProgressDots(done: runner.index, total: runner.total)
                }
                Eyebrow("Question \(runner.index + 1) of \(runner.total)")
                Text(q.prompt)
                    .font(Theme.font(.title3, weight: .bold))
                    .foregroundColor(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                QuestionBody(question: q, locked: runner.feedback != nil) { correct in
                    runner.submit(correct: correct)
                    announceFeedback()
                }
                .id(q.id)

                if let fb = runner.feedback {
                    FeedbackBox(feedback: fb)
                }

                HStack(spacing: 10) {
                    if runner.feedback != nil {
                        Button(runner.isLastQuestion ? "See my stars" : "Next question") { next() }
                            .buttonStyle(PencilButtonStyle())
                            .accessibilityIdentifier("nextQuestion")
                    }
                    ReadToMeButton(text: readAloudText(q))
                }
            }
            .id(q.id)
            .popIn()
        }
    }

    private func readAloudText(_ q: Question) -> String {
        if let fb = runner.feedback { return (fb.correct ? "Yes! " : "Not quite. ") + fb.why }
        var parts = [q.prompt]
        if let s = q.sentence { parts.append(s) }
        if let s = q.sentences { parts.append(contentsOf: s) }
        return parts.joined(separator: " ")
    }

    private func announceFeedback() {
        guard let fb = runner.feedback else { return }
        let text = fb.correct ? "Yes! \(fb.why)" : "Not quite. The answer is: \(fb.answer). \(fb.why)"
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    private func next() {
        if runner.advance() {
            store.recordLesson(profileID: profileID, lessonID: runner.lesson.id,
                               correct: runner.correctCount, total: runner.total, missed: runner.missed)
            onFinished()
        }
    }

    // MARK: Result

    private var resultCard: some View {
        let stars = runner.stars
        let name = store.profiles.first { $0.id == profileID }?.name ?? ""
        let who = name.isEmpty ? "" : ", \(name)"
        let message: String
        switch stars {
        case 3: message = "Perfect score\(who)! Super writer."
        case 2: message = "Great work\(who)!"
        default: message = "Good try\(who)! Read the rule again and play once more."
        }
        return NotebookPaper {
            Text(message)
                .font(Theme.font(.title, weight: .heavy))
                .foregroundColor(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            StarRow(filled: stars, size: 56)
            Text("You got \(runner.correctCount) of \(runner.total) right on the first try.")
                .font(Theme.font(.title3))
                .foregroundColor(Theme.ink)
                .accessibilityIdentifier("resultSummary")
            VStack(alignment: .leading, spacing: 10) {
                if let nextTitle {
                    Button("Next: \(nextTitle)") { onNext() }
                        .buttonStyle(PencilButtonStyle())
                        .accessibilityIdentifier("nextStep")
                } else {
                    Button("Back to all weeks") { presentationMode.wrappedValue.dismiss() }
                        .buttonStyle(PencilButtonStyle())
                }
                Button("Play again") { runner.restart() }
                    .buttonStyle(PencilButtonStyle(ghost: true))
            }
        }
        .popIn()
    }
}

private struct ProgressDots: View {
    let done: Int
    let total: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<total, id: \.self) { i in
                Circle().fill(i < done ? Theme.pencil : Theme.starOff).frame(width: 12, height: 12)
            }
        }
        // Decorative: the "Question N of 6" label right below already says this to VoiceOver.
        .accessibilityHidden(true)
    }
}

struct FeedbackBox: View {
    let feedback: LessonRunner.Feedback

    var body: some View {
        HStack(spacing: 0) {
            Rectangle().fill(feedback.correct ? Theme.good : Theme.bad).frame(width: 6)
            VStack(alignment: .leading, spacing: 6) {
                if feedback.correct {
                    Text("Yes! ").font(Theme.font(.headline, weight: .heavy)) + Text(feedback.why).font(Theme.font(.body))
                } else {
                    Text("Not quite. ").font(Theme.font(.headline, weight: .heavy)) + Text("The answer is:").font(Theme.font(.body))
                    Text(feedback.answer).font(Theme.font(.body, weight: .bold))
                    Text(feedback.why).font(Theme.font(.body))
                }
            }
            .foregroundColor(Theme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .padding(12)
            Spacer(minLength: 0)
        }
        .background(feedback.correct ? Theme.goodBackground : Theme.badBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(feedback.correct ? "feedbackRight" : "feedbackWrong")
    }
}
