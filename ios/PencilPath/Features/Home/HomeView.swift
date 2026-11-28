import SwiftUI

/// The writer's home: stars, streak, the recommended next lesson, and every week of the grade.
/// All lessons stay open; the path just recommends an order.
struct HomeView: View {
    let profileID: UUID
    @EnvironmentObject private var store: ProgressStore
    @EnvironmentObject private var library: ContentLibrary
    /// The grade being browsed. Starts at the writer's grade; switching here doesn't change the profile.
    @State private var browsingGrade: Int?
    /// The lesson being shown. Navigation lives here, not inside the cards, so rebuilding the card grid
    /// (for example when the text size changes) can never pop a child out of a lesson.
    @State private var openStep: PathStep?
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.sizeCategory) private var sizeCategory

    var body: some View {
        if let profile = store.profiles.first(where: { $0.id == profileID }) {
            content(profile)
        }
    }

    private func content(_ profile: Profile) -> some View {
        let grade = browsingGrade ?? profile.grade
        let steps = library.steps(grade: grade)
        let next = profile.nextStep(in: steps, grade: grade)

        return ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header(profile)
                tally(profile, next: next, steps: steps)
                if let next {
                    nextCard(next, profile: profile)
                } else if !steps.isEmpty {
                    Text("You finished every lesson in grade \(grade)! Replay any lesson to earn more stars.")
                        .font(Theme.font(.title3, weight: .bold))
                        .foregroundColor(Theme.good)
                }
                gradePicker(selected: grade)
                if let check = library.placements[grade], !steps.contains(where: profile.isComplete) {
                    NavigationLink(destination: PlacementView(check: check, profileID: profile.id)) {
                        Label("Not sure where to start? Take the 10-question placement check.", systemImage: "map.fill")
                            .font(Theme.font(.body, weight: .bold))
                            .foregroundColor(Theme.ink)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, minHeight: Theme.tapSize, alignment: .leading)
                            .padding(.horizontal, 14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.chip))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("placementLink")
                }
                if steps.isEmpty {
                    Text("Grade \(grade) lessons are on the way.")
                        .font(Theme.font(.title3))
                        .foregroundColor(Theme.soft)
                        .padding(.vertical, 20)
                } else {
                    ForEach(library.units(grade: grade)) { unit in
                        UnitSection(unit: unit, profile: profile, nextID: next?.id) { openStep = $0 }
                    }
                }
                GrownUpsButton()
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
            .padding(16)
            .readableWidth()
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarHidden(true)
        .background(
            NavigationLink(
                destination: Group {
                    if let step = openStep { StepView(start: step, profileID: profile.id) }
                },
                isActive: Binding(get: { openStep != nil }, set: { if !$0 { openStep = nil } }),
                label: { EmptyView() })
            .hidden()
        )
    }

    private func header(_ profile: Profile) -> some View {
        let switchButton = Button {
            store.selectProfile(nil)
        } label: {
            // Icon only on narrow screens so the greeting keeps its room.
            if sizeClass == .compact {
                Image(systemName: "person.2.fill").font(Theme.font(.callout, weight: .bold))
            } else {
                Label("Switch", systemImage: "person.2.fill").font(Theme.font(.callout, weight: .bold))
            }
        }
        .buttonStyle(PillButtonStyle())
        .accessibilityLabel("Switch writer")

        let greeting = VStack(alignment: .leading, spacing: 2) {
            Text("Hi, \(profile.name)!")
                .font(Theme.font(.title, weight: .heavy))
                .foregroundColor(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("Pencil Path · Grade \(profile.grade)")
                .font(Theme.font(.subheadline))
                .foregroundColor(Theme.soft)
                .fixedSize(horizontal: false, vertical: true)
        }

        // At the largest text sizes there's no room side by side, so stack the header.
        return Group {
            if sizeCategory.isAccessibilityCategory {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        AvatarView(id: profile.avatar, size: 56).accessibilityHidden(true)
                        Spacer()
                        switchButton
                    }
                    greeting
                }
            } else {
                HStack(spacing: 12) {
                    AvatarView(id: profile.avatar, size: 56).accessibilityHidden(true)
                    greeting
                    Spacer(minLength: 8)
                    switchButton
                }
            }
        }
    }

    private func tally(_ profile: Profile, next: PathStep?, steps: [PathStep]) -> some View {
        let streak = DayKey.streak(activeDays: profile.activeDays)
        let week = next?.weekNumber ?? steps.last?.weekNumber
        var chips: [(String, String, String)] = [("\(profile.totalStars)", "stars", "star.fill"), ("\(streak)", "streak", "flame.fill")]
        if let week { chips.append(("\(week)", "week", "calendar")) }
        // Chips wrap onto a new line instead of squeezing their words on narrow screens.
        return FlowLayout(count: chips.count, spacing: 10) { i in
            TallyChip(value: chips[i].0, label: chips[i].1, symbol: chips[i].2).fixedSize()
        }
    }

    private func nextCard(_ step: PathStep, profile: Profile) -> some View {
        Button { openStep = step } label: {
            VStack(alignment: .leading, spacing: 8) {
                Eyebrow("Next lesson · Week \(step.weekNumber), \(step.dayLabel)", color: Theme.pencilInk.opacity(0.8))
                Text(step.title)
                    .font(Theme.font(.title2, weight: .heavy))
                    .foregroundColor(Theme.pencilInk)
                HStack {
                    Text(step.kind == .writing ? "Start writing" : "Let's go")
                        .font(Theme.font(.headline, weight: .bold))
                    Image(systemName: "arrow.right.circle.fill")
                }
                .foregroundColor(Theme.pencilInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 20).fill(Theme.pencil))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Next lesson: \(step.title). Week \(step.weekNumber), \(step.dayLabel).")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("nextLesson")
    }

    private func gradePicker(selected: Int) -> some View {
        let grades = ContentLibrary.supportedGrades
        return FlowLayout(count: grades.count, spacing: 8) { i in
            Button("Grade \(grades[i])") { browsingGrade = grades[i] }
                .font(Theme.font(.headline, weight: .bold))
                .buttonStyle(OptionButtonStyle(mark: grades[i] == selected ? .selected : .none))
                .fixedSize()
                .accessibilityAddTraits(grades[i] == selected ? .isSelected : [])
        }
    }
}

private struct TallyChip: View {
    let value: String
    let label: String
    let symbol: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol).foregroundColor(Theme.pencil)
            Text(value).font(Theme.font(.title3, weight: .heavy)).monospacedDigit()
            Text(label).font(Theme.font(.subheadline))
        }
        .foregroundColor(Theme.ink)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.paper))
        .accessibilityElement(children: .combine)
    }
}

/// One unit: its weeks, each with day cards.
private struct UnitSection: View {
    let unit: UnitContent
    let profile: Profile
    let nextID: String?
    let onOpen: (PathStep) -> Void
    @EnvironmentObject private var library: ContentLibrary
    @Environment(\.sizeCategory) private var sizeCategory

    /// Card width grows with the text size, so big text gets fewer, wider columns instead of clipping.
    @ScaledMetric(relativeTo: .headline) private var cardWidth: CGFloat = 140
    private var columns: [GridItem] { [GridItem(.adaptive(minimum: cardWidth), spacing: 10)] }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Unit \(unit.unit): \(unit.title)")
                .font(Theme.font(.title2, weight: .heavy))
                .foregroundColor(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            ForEach(unit.weeks) { week in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Eyebrow("Week \(week.number)")
                        Text(week.theme)
                            .font(Theme.font(.title3, weight: .bold))
                            .foregroundColor(Theme.ink)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(library.steps(unitID: unit.id).filter { $0.weekID == week.id }) { step in
                            DayCard(step: step, profile: profile, isNext: step.id == nextID, onOpen: onOpen)
                        }
                    }
                    // Lazy grids keep old row heights when the text size changes while the app is open,
                    // which can clip card text. A new identity per size forces a fresh layout.
                    .id(sizeCategory)
                }
            }
        }
    }
}

private struct DayCard: View {
    let step: PathStep
    let profile: Profile
    let isNext: Bool
    let onOpen: (PathStep) -> Void

    var body: some View {
        Button { onOpen(step) } label: {
            VStack(alignment: .leading, spacing: 6) {
                Eyebrow(step.dayLabel)
                Text(step.title)
                    .font(Theme.font(.headline, weight: .bold))
                    .foregroundColor(Theme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                status
            }
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 16).fill(step.kind == .practice ? Theme.paper : Theme.chip))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(isNext ? Theme.pencil : .clear, lineWidth: 3))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(step.id)
    }

    @ViewBuilder private var status: some View {
        switch step.kind {
        case .practice, .review:
            StarRow(filled: profile.stars(step.id))
        case .writing:
            if profile.isComplete(step) {
                Text("Finished").font(Theme.font(.subheadline, weight: .bold)).foregroundColor(Theme.good)
            } else {
                Text("Writing challenge").font(Theme.font(.subheadline)).foregroundColor(Theme.soft)
            }
        }
    }

    private var accessibilityText: String {
        var parts = ["\(step.dayLabel): \(step.title)"]
        switch step.kind {
        case .practice, .review: parts.append("\(profile.stars(step.id)) of 3 stars")
        case .writing: parts.append(profile.isComplete(step) ? "Finished" : "Not finished")
        }
        if isNext { parts.append("Recommended next") }
        return parts.joined(separator: ". ")
    }
}
