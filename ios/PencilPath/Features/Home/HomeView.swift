import SwiftUI

/// The writer's home: stars, streak, the recommended next lesson, and every week of the grade.
/// All lessons stay open; the path just recommends an order.
struct HomeView: View {
    let profileID: UUID
    @EnvironmentObject private var store: ProgressStore
    @EnvironmentObject private var library: ContentLibrary
    /// The grade being browsed. Starts at the writer's grade; switching here doesn't change the profile.
    @State private var browsingGrade: Int?
    @Environment(\.horizontalSizeClass) private var sizeClass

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
                        UnitSection(unit: unit, profile: profile, nextID: next?.id)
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
    }

    private func header(_ profile: Profile) -> some View {
        HStack(spacing: 12) {
            AvatarView(id: profile.avatar, size: 56)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Hi, \(profile.name)!")
                    .font(Theme.font(.title, weight: .heavy))
                    .foregroundColor(Theme.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                Text("Pencil Path · Grade \(profile.grade)")
                    .font(Theme.font(.subheadline))
                    .foregroundColor(Theme.soft)
            }
            Spacer(minLength: 8)
            Button {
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
        }
    }

    private func tally(_ profile: Profile, next: PathStep?, steps: [PathStep]) -> some View {
        let streak = DayKey.streak(activeDays: profile.activeDays)
        let week = next?.weekNumber ?? steps.last?.weekNumber
        return HStack(spacing: 10) {
            TallyChip(value: "\(profile.totalStars)", label: "stars", symbol: "star.fill")
            TallyChip(value: "\(streak)", label: "streak", symbol: "flame.fill")
            if let week { TallyChip(value: "\(week)", label: "week", symbol: "calendar").accessibilityLabel("Week \(week)") }
        }
    }

    private func nextCard(_ step: PathStep, profile: Profile) -> some View {
        NavigationLink(destination: StepView(start: step, profileID: profile.id)) {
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
        HStack(spacing: 8) {
            ForEach(ContentLibrary.supportedGrades, id: \.self) { g in
                Button("Grade \(g)") { browsingGrade = g }
                    .font(Theme.font(.headline, weight: .bold))
                    .buttonStyle(OptionButtonStyle(mark: g == selected ? .selected : .none))
                    .accessibilityAddTraits(g == selected ? .isSelected : [])
            }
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
    @EnvironmentObject private var library: ContentLibrary

    private let columns = [GridItem(.adaptive(minimum: 140), spacing: 10)]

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
                            DayCard(step: step, profile: profile, isNext: step.id == nextID)
                        }
                    }
                }
            }
        }
    }
}

private struct DayCard: View {
    let step: PathStep
    let profile: Profile
    let isNext: Bool

    var body: some View {
        NavigationLink(destination: StepView(start: step, profileID: profile.id)) {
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
