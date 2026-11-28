import SwiftUI
import UIKit

/// The grown-up area, reached only through the parental gate: progress per child, writing, and settings.
struct ParentAreaView: View {
    let onDone: () -> Void
    @EnvironmentObject private var store: ProgressStore
    @EnvironmentObject private var library: ContentLibrary

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Writers")) {
                    if store.profiles.isEmpty {
                        Text("No writers yet.").foregroundColor(Theme.soft)
                    }
                    ForEach(store.profiles) { profile in
                        NavigationLink(destination: ParentProfileView(profileID: profile.id)) {
                            HStack(spacing: 12) {
                                AvatarView(id: profile.avatar, size: 40).accessibilityHidden(true)
                                VStack(alignment: .leading) {
                                    Text(profile.name).font(Theme.font(.headline, weight: .bold))
                                    Text("Grade \(profile.grade) · \(profile.totalStars) stars")
                                        .font(Theme.font(.subheadline)).foregroundColor(Theme.soft)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .accessibilityIdentifier("parent-\(profile.name)")
                    }
                }
                Section(header: Text("About Pencil Path")) {
                    Text("Pencil Path works offline and collects no data. Progress is saved only on this device.")
                        .font(Theme.font(.footnote))
                        .foregroundColor(Theme.soft)
                    Text("Fonts: Andika by SIL International and Grandstander by the Grandstander Project Authors, both under the SIL Open Font License 1.1.")
                        .font(Theme.font(.footnote))
                        .foregroundColor(Theme.soft)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Parent area")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done", action: onDone) }
            }
        }
        .navigationViewStyle(.stack)
    }
}

/// One writer's progress, writing and settings.
struct ParentProfileView: View {
    let profileID: UUID
    @EnvironmentObject private var store: ProgressStore
    @EnvironmentObject private var library: ContentLibrary
    @Environment(\.presentationMode) private var presentationMode
    @State private var confirmReset = false
    @State private var confirmDelete = false
    @State private var shareItems: [Any]?

    private var profile: Profile? { store.profiles.first { $0.id == profileID } }

    var body: some View {
        Group {
            if let profile {
                content(profile, report: ProgressReport(profile: profile, library: library))
            } else {
                Text("This writer was removed.").foregroundColor(Theme.soft)
            }
        }
        .navigationTitle(profile?.name ?? "Writer")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: Binding(get: { shareItems != nil }, set: { if !$0 { shareItems = nil } })) {
            ShareSheet(items: shareItems ?? [])
        }
    }

    private func content(_ profile: Profile, report: ProgressReport) -> some View {
        List {
            Section(header: Text("Progress")) {
                LabeledRow(label: "Day streak", value: "\(report.streak)")
                ForEach(report.grades.filter { $0.lessonsDone > 0 || $0.writingDone > 0 || $0.grade == profile.grade }, id: \.grade) { g in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Grade \(g.grade)").font(Theme.font(.headline, weight: .bold))
                        Text("\(g.lessonsDone) of \(g.lessonsTotal) lessons · \(g.stars) of \(g.starsPossible) stars")
                        Text("\(g.writingDone) of \(g.writingTotal) writing challenges finished")
                    }
                    .font(Theme.font(.subheadline))
                    .padding(.vertical, 4)
                    .accessibilityElement(children: .combine)
                }
            }

            Section(header: Text("Skills that need practice"),
                    footer: Text("Lessons with 1 star, or 3 or more wrong answers on the latest try.")) {
                if report.needsPractice.isEmpty {
                    Text("Nothing right now. Great work!").foregroundColor(Theme.soft)
                }
                ForEach(report.needsPractice, id: \.lessonID) { item in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title).font(Theme.font(.body, weight: .bold))
                        Text("\(item.where_) · \(item.stars) star\(item.stars == 1 ? "" : "s") · \(item.wrong) wrong")
                            .font(Theme.font(.footnote)).foregroundColor(Theme.soft)
                    }
                    .accessibilityElement(children: .combine)
                }
            }

            Section(header: Text("Writing")) {
                let pieces = writingPieces(profile)
                if pieces.isEmpty {
                    Text("No writing yet.").foregroundColor(Theme.soft)
                }
                ForEach(pieces, id: \.id) { piece in
                    NavigationLink(destination: WritingReaderView(title: piece.title, record: piece.record)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(piece.title).font(Theme.font(.body, weight: .bold))
                            Text(piece.record.done ? "Finished" : "Draft")
                                .font(Theme.font(.footnote))
                                .foregroundColor(piece.record.done ? Theme.good : Theme.soft)
                        }
                    }
                }
            }

            Section(header: Text("Settings")) {
                Picker("Grade", selection: Binding(get: { profile.grade }, set: { store.setGrade(profileID: profileID, grade: $0) })) {
                    ForEach(ContentLibrary.supportedGrades, id: \.self) { Text("Grade \($0)").tag($0) }
                }
                .accessibilityIdentifier("parentGradePicker")
                if let start = profile.startUnits?[String(profile.grade)] {
                    HStack {
                        Text("Placement suggests starting at Unit \(start)")
                        Spacer()
                        Button("Clear") { store.setStartUnit(profileID: profileID, grade: profile.grade, unit: nil) }
                    }
                }
                Button {
                    shareItems = exportItems(report)
                } label: {
                    Label("Export progress summary", systemImage: "square.and.arrow.up")
                }
                .accessibilityIdentifier("exportSummary")
                Button("Reset all progress") { confirmReset = true }
                    .foregroundColor(Theme.bad)
                Button("Delete this writer") { confirmDelete = true }
                    .foregroundColor(Theme.bad)
            }
        }
        .listStyle(.insetGrouped)
        .confirmationDialog("Reset all of \(profile.name)'s stars, writing and streak? This can't be undone.",
                            isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset progress", role: .destructive) { store.resetProgress(profileID: profileID) }
        }
        .confirmationDialog("Delete \(profile.name) and all of their progress? This can't be undone.",
                            isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete writer", role: .destructive) {
                store.deleteProfile(profileID)
                presentationMode.wrappedValue.dismiss()
            }
        }
    }

    private struct Piece { let id: String; let title: String; let record: WritingRecord }

    /// Saved writing in path order.
    private func writingPieces(_ profile: Profile) -> [Piece] {
        ContentLibrary.supportedGrades.flatMap { library.steps(grade: $0) }
            .filter { $0.kind == .writing }
            .compactMap { step in
                guard let record = profile.writing[step.id], !record.text.isBlank || !record.planTopic.isBlank else { return nil }
                return Piece(id: step.id, title: "Grade \(step.grade), Week \(step.weekNumber): \(step.title)", record: record)
            }
    }

    /// A text summary plus a PDF file, both offered in the share sheet.
    private func exportItems(_ report: ProgressReport) -> [Any] {
        let safeName = report.profile.name.components(separatedBy: CharacterSet.alphanumerics.inverted).joined()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Pencil Path - \(safeName.isEmpty ? "Writer" : safeName).pdf")
        try? report.pdf().write(to: url, options: .atomic)
        return [report.text(), url]
    }
}

private struct LabeledRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack {
            Text(label)
            Spacer()
            Text(value).foregroundColor(Theme.soft).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

/// Read-only view of a child's writing, with their plan.
struct WritingReaderView: View {
    let title: String
    let record: WritingRecord

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).font(Theme.font(.title3, weight: .heavy))
                if !record.planTopic.isBlank {
                    VStack(alignment: .leading, spacing: 4) {
                        Eyebrow("Plan")
                        Text(record.planTopic).font(Theme.font(.body, weight: .bold))
                        ForEach(Array(record.planDetails.filter { !$0.isBlank }.enumerated()), id: \.offset) { _, d in
                            Text("• \(d)").font(Theme.font(.body))
                        }
                    }
                }
                Eyebrow(record.done ? "Finished writing" : "Draft")
                Text(record.text.isBlank ? "No writing yet." : record.text)
                    .font(Theme.font(.title3))
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                if !record.text.isBlank {
                    ReadToMeButton(text: record.text, label: "Read it aloud")
                }
            }
            .foregroundColor(Theme.ink)
            .padding(16)
            .readableWidth()
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// UIActivityViewController for iOS 15 (ShareLink needs iOS 16).
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
