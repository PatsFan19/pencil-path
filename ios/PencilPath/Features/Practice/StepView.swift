import SwiftUI

/// Hosts one step of the path (lesson, writing or review) and moves on to the next step in place,
/// so "Next lesson" doesn't stack screens.
struct StepView: View {
    let profileID: UUID
    @State private var step: PathStep
    @State private var celebratingUnit: UnitContent?

    @EnvironmentObject private var store: ProgressStore
    @EnvironmentObject private var library: ContentLibrary

    init(start: PathStep, profileID: UUID) {
        self.profileID = profileID
        _step = State(initialValue: start)
    }

    private var nextStep: PathStep? { library.step(after: step.id) }

    var body: some View {
        Group {
            switch step.kind {
            case .practice, .review:
                if let lesson = library.lesson(step.id) {
                    LessonFlowView(lesson: lesson, step: step, profileID: profileID, nextTitle: nextStep?.title,
                                   onFinished: checkUnitComplete, onNext: goNext)
                        .id(step.id)
                }
            case .writing:
                if let challenge = library.writing(step.id) {
                    WritingView(challenge: challenge, step: step, profileID: profileID, nextTitle: nextStep?.title,
                                onFinished: checkUnitComplete, onNext: goNext)
                        .id(step.id)
                }
            }
        }
        .navigationTitle("Week \(step.weekNumber) · \(step.dayLabel)")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
        .overlay(
            Group {
                if let unit = celebratingUnit {
                    UnitCelebrationView(unit: unit) { celebratingUnit = nil }
                }
            }
        )
    }

    private func goNext() {
        Speaker.shared.stop()
        if let next = nextStep { step = next }
    }

    /// Celebrate once, the first time every step in this unit is done.
    private func checkUnitComplete() {
        guard let profile = store.profiles.first(where: { $0.id == profileID }),
              !profile.celebratedUnits.contains(step.unitID),
              let unit = library.units.first(where: { $0.id == step.unitID }) else { return }
        let steps = library.steps(unitID: step.unitID)
        guard !steps.isEmpty, steps.allSatisfy(profile.isComplete) else { return }
        store.markCelebrated(profileID: profileID, unitID: unit.id)
        celebratingUnit = unit
    }
}

/// A short celebration when a unit is finished. With Reduce Motion it appears without movement.
struct UnitCelebrationView: View {
    let unit: UnitContent
    let onDone: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var burst = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
                .accessibilityHidden(true)
            VStack(spacing: 18) {
                ZStack {
                    ForEach(0..<8, id: \.self) { i in
                        Image(systemName: "star.fill")
                            .font(.system(size: 22))
                            .foregroundColor(Theme.pencil)
                            .offset(y: burst ? -70 : 0)
                            .rotationEffect(.degrees(Double(i) * 45))
                            .opacity(burst ? 1 : 0)
                    }
                    Image(systemName: "star.circle.fill")
                        .font(.system(size: 72))
                        .foregroundColor(Theme.pencil)
                }
                .frame(height: 170)
                .accessibilityHidden(true)
                Text("You finished Unit \(unit.unit)!")
                    .font(Theme.font(.title, weight: .heavy))
                    .multilineTextAlignment(.center)
                Text(unit.title)
                    .font(Theme.font(.title3))
                    .foregroundColor(Theme.soft)
                Button("Hooray!", action: onDone)
                    .buttonStyle(PencilButtonStyle())
                    .accessibilityIdentifier("celebrationDone")
            }
            .foregroundColor(Theme.ink)
            .padding(28)
            .frame(maxWidth: 420)
            .background(RoundedRectangle(cornerRadius: 24).fill(Theme.paper))
            .padding(24)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
        }
        .onAppear {
            if reduceMotion {
                burst = true
            } else {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { burst = true }
            }
            UIAccessibility.post(notification: .announcement, argument: "You finished Unit \(unit.unit), \(unit.title)!")
        }
    }
}
