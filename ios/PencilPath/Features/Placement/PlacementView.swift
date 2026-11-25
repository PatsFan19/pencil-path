import SwiftUI
import UIKit

/// The optional 10-question placement check for one grade. It reuses the lesson runner and question
/// views, then suggests a starting unit. Nothing is scored or starred.
struct PlacementView: View {
    let check: PlacementCheck
    let profileID: UUID
    @EnvironmentObject private var store: ProgressStore
    @EnvironmentObject private var library: ContentLibrary
    @Environment(\.presentationMode) private var presentationMode
    @StateObject private var runner: LessonRunner

    init(check: PlacementCheck, profileID: UUID) {
        self.check = check
        self.profileID = profileID
        _runner = StateObject(wrappedValue: LessonRunner(lesson: check.asLesson))
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                Color.clear.frame(height: 0).id("top")
                Group {
                    switch runner.phase {
                    case .rule: intro
                    case .question: questionCard
                    case .result: result
                    }
                }
                .padding(16)
                .readableWidth()
            }
            .onChange(of: runner.index) { _ in proxy.scrollTo("top", anchor: .top) }
            .onChange(of: runner.phase) { _ in proxy.scrollTo("top", anchor: .top) }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Placement Check")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
    }

    private var intro: some View {
        NotebookPaper {
            Text(check.title)
                .font(Theme.font(.title2, weight: .heavy))
                .accessibilityAddTraits(.isHeader)
            Text(check.asLesson.rule)
                .font(Theme.font(.title3))
                .fixedSize(horizontal: false, vertical: true)
            ReadToMeButton(text: check.asLesson.rule)
            Button("Start the check") { runner.start() }
                .buttonStyle(PencilButtonStyle())
                .accessibilityIdentifier("startPlacement")
        }
        .foregroundColor(Theme.ink)
    }

    @ViewBuilder private var questionCard: some View {
        if let q = runner.question {
            NotebookPaper {
                Eyebrow("Question \(runner.index + 1) of \(runner.total)")
                Text(q.prompt)
                    .font(Theme.font(.title3, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                QuestionBody(question: q, locked: runner.feedback != nil) { correct in
                    runner.submit(correct: correct)
                }
                .id(q.id)
                if let fb = runner.feedback { FeedbackBox(feedback: fb) }
                HStack(spacing: 10) {
                    if runner.feedback != nil {
                        Button(runner.isLastQuestion ? "See where to start" : "Next question") { runner.advance() }
                            .buttonStyle(PencilButtonStyle())
                            .accessibilityIdentifier("nextQuestion")
                    }
                    ReadToMeButton(text: q.prompt + " " + (q.sentence ?? ""))
                }
            }
            .foregroundColor(Theme.ink)
            .id(q.id)
        }
    }

    private var result: some View {
        let unit = check.suggestedUnit(missedQuestionIDs: runner.missed)
        let unitTitle = unit.flatMap { u in library.units(grade: check.grade).first { $0.unit == u }?.title }
        return NotebookPaper {
            Text("You got \(runner.correctCount) of \(runner.total) right!")
                .font(Theme.font(.title, weight: .heavy))
                .accessibilityIdentifier("placementScore")
            if let unit {
                Text("A great place to start is Unit \(unit)\(unitTitle.map { ": \($0)" } ?? ""). You can still open any lesson you like.")
                    .font(Theme.font(.title3))
                    .fixedSize(horizontal: false, vertical: true)
                Button("Start at Unit \(unit)") {
                    store.setStartUnit(profileID: profileID, grade: check.grade, unit: unit)
                    presentationMode.wrappedValue.dismiss()
                }
                .buttonStyle(PencilButtonStyle())
                .accessibilityIdentifier("acceptPlacement")
            } else {
                Text(check.grade < 5
                     ? "Wow, you know a lot! Start anywhere in grade \(check.grade), or ask a grown-up about trying grade \(check.grade + 1)."
                     : "Wow, you know a lot! Start anywhere in grade 5, and look for lessons that feel challenging.")
                    .font(Theme.font(.title3))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button("Back to home") { presentationMode.wrappedValue.dismiss() }
                .buttonStyle(PencilButtonStyle(ghost: true))
        }
        .foregroundColor(Theme.ink)
        .onAppear {
            UIAccessibility.post(notification: .announcement, argument: "You got \(runner.correctCount) of \(runner.total) right.")
        }
    }
}
