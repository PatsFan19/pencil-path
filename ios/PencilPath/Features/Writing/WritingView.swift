import SwiftUI

/// Day 4 writing challenge: prompt, optional plan (grades 4–5), a big editor with live checks,
/// a self-check list, "Read it back to me", and drafts that save as the child types.
struct WritingView: View {
    let challenge: WritingChallenge
    let step: PathStep
    let profileID: UUID
    let nextTitle: String?
    let onFinished: () -> Void
    let onNext: () -> Void

    @EnvironmentObject private var store: ProgressStore
    @EnvironmentObject private var library: ContentLibrary
    @Environment(\.presentationMode) private var presentationMode
    @State private var record = WritingRecord()
    @State private var loaded = false
    /// Title of the earlier challenge whose work was just carried in, for a one-time note.
    @State private var carriedFrom: String?
    @State private var showExample = false
    @State private var planning = false
    @State private var justSaved = false

    var body: some View {
        ScrollView {
            NotebookPaper {
                Text("Week \(step.weekNumber) Writing Challenge: \(challenge.title)")
                    .font(Theme.font(.title2, weight: .heavy))
                    .foregroundColor(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(challenge.prompt)
                    .font(Theme.font(.title3))
                    .foregroundColor(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    ReadToMeButton(text: challenge.prompt)
                    Button(showExample ? "Hide the example" : "Show an example") { showExample.toggle() }
                        .font(Theme.font(.callout, weight: .bold))
                        .buttonStyle(PillButtonStyle())
                }
                if showExample {
                    Text(challenge.sample)
                        .font(Theme.font(.title3).italic())
                        .foregroundColor(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel("Example: \(challenge.sample)")
                }

                if let from = carriedFrom {
                    Label("Your work from \u{201C}\(from)\u{201D} is here, so you can keep building on it.", systemImage: "arrow.down.doc.fill")
                        .font(Theme.font(.body, weight: .bold))
                        .foregroundColor(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.goodBackground))
                        .accessibilityIdentifier("carriedForward")
                }

                if let plan = challenge.plan, planning {
                    PlanStepView(plan: plan, record: $record) {
                        planning = false
                        persist()
                    }
                } else {
                    editor
                }
            }
            .padding(16)
            .readableWidth()
        }
        .background(Theme.background.ignoresSafeArea())
        .onAppear(perform: load)
        .onDisappear { store.saveNow() }
    }

    private var editor: some View {
        Group {
            if challenge.plan != nil {
                PlanSummary(record: record) { planning = true }
            }
            ZStack(alignment: .topLeading) {
                if record.text.isEmpty {
                    Text("Start writing here…")
                        .font(Theme.font(.title3))
                        .foregroundColor(Theme.soft)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 16)
                        .accessibilityHidden(true)
                }
                TextEditor(text: Binding(get: { record.text }, set: { record.text = $0; justSaved = false; persist() }))
                    .font(Theme.font(.title3))
                    .foregroundColor(Theme.ink)
                    .clearTextEditorBackground()
                    .frame(minHeight: 240)
                    .padding(8)
                    .accessibilityLabel("Your writing")
                    .accessibilityIdentifier("writingEditor")
            }
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.paper.opacity(0.6)))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.rule, lineWidth: 2))

            ReadToMeButton(text: record.text, label: "Read it back to me")
                .disabled(record.text.isBlank)

            Eyebrow("Pencil Path checks")
            AutoCheckList(challenge: challenge, text: record.text)

            Eyebrow("Check your own work")
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(challenge.selfChecks.enumerated()), id: \.offset) { i, check in
                    SelfCheckRow(text: check, isOn: Binding(
                        get: { record.selfChecks.indices.contains(i) && record.selfChecks[i] },
                        set: { value in
                            while record.selfChecks.count < challenge.selfChecks.count { record.selfChecks.append(false) }
                            record.selfChecks[i] = value
                            persist()
                        }))
                }
            }

            Button(record.done ? "Finished! Save changes" : "I'm finished") { finish() }
                .buttonStyle(PencilButtonStyle())
                .disabled(record.text.trimmingCharacters(in: .whitespacesAndNewlines).count < 15)
                .accessibilityIdentifier("finishWriting")

            if justSaved {
                VStack(alignment: .leading, spacing: 10) {
                    (Text("Saved. ").font(Theme.font(.headline, weight: .heavy))
                     + Text("Read it out loud to a grown-up and fix one thing together.").font(Theme.font(.body)))
                        .foregroundColor(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.goodBackground))
                        .accessibilityIdentifier("writingSaved")
                    if let nextTitle {
                        Button("Next: \(nextTitle)") { onNext() }
                            .buttonStyle(PencilButtonStyle())
                    } else {
                        Button("Back to all weeks") { presentationMode.wrappedValue.dismiss() }
                            .buttonStyle(PencilButtonStyle())
                    }
                }
            }
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        let saved = store.profiles.first { $0.id == profileID }?.writing
        let earlier = challenge.continues.flatMap { saved?[$0] }
        let start = WritingRecord.starting(existing: saved?[challenge.id], earlier: earlier,
                                           detailCount: challenge.plan?.detailCount ?? 0)
        record = start.record
        if start.carried {
            carriedFrom = challenge.continues.flatMap { library.writing($0)?.title }
            persist()   // save the copy so it's this challenge's own draft from now on
        }
        if challenge.plan != nil {
            // Start with the plan until the child has begun drafting.
            planning = record.text.isBlank
        }
    }

    private func persist() {
        store.saveWriting(profileID: profileID, challengeID: challenge.id, record: record)
    }

    private func finish() {
        record.done = true
        store.saveWriting(profileID: profileID, challengeID: challenge.id, record: record, finished: true)
        justSaved = true
        UIAccessibility.post(notification: .announcement, argument: "Saved. Read it out loud to a grown-up and fix one thing together.")
        onFinished()
    }
}

/// Live automatic checks plus the always-on warnings.
struct AutoCheckList: View {
    let challenge: WritingChallenge
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(challenge.autoChecks.enumerated()), id: \.offset) { _, check in
                let ok = WritingChecker.passes(check, text: text)
                Label {
                    Text(check.label)
                } icon: {
                    Image(systemName: ok ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(ok ? Theme.good : Theme.soft)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(check.label): \(ok ? "done" : "not yet")")
            }
            ForEach(WritingChecker.warnings(text), id: \.self) { warning in
                Label(warning, systemImage: "exclamationmark.circle.fill")
                    .foregroundColor(Theme.bad)
            }
        }
        .font(Theme.font(.body))
        .foregroundColor(Theme.ink)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier("autoChecks")
    }
}

struct SelfCheckRow: View {
    let text: String
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: isOn ? "checkmark.square.fill" : "square")
                    .font(.system(size: 24))
                    .foregroundColor(isOn ? Theme.good : Theme.soft)
                Text(text)
                    .font(Theme.font(.body))
                    .foregroundColor(Theme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(text)
        .accessibilityValue(isOn ? "checked" : "not checked")
    }
}

/// The child's plan, kept in view above the editor while they draft.
struct PlanSummary: View {
    let record: WritingRecord
    let onEdit: () -> Void

    var body: some View {
        let details = record.planDetails.filter { !$0.isBlank }
        VStack(alignment: .leading, spacing: 6) {
            Eyebrow("My plan")
            if !record.planTopic.isBlank {
                Text(record.planTopic)
                    .font(Theme.font(.body, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(Array(details.enumerated()), id: \.offset) { _, detail in
                Label(detail, systemImage: "circle.fill")
                    .labelStyle(BulletLabelStyle())
                    .font(Theme.font(.body))
            }
            Button("Edit my plan", action: onEdit)
                .font(Theme.font(.callout, weight: .bold))
                .buttonStyle(PillButtonStyle())
        }
        .foregroundColor(Theme.ink)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.chip))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("planSummary")
    }
}

/// A small dot instead of a full-size icon, for plan details.
private struct BulletLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            configuration.icon.font(.system(size: 6)).foregroundColor(Theme.soft)
            configuration.title.fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Grades 4–5: a topic sentence and a few details before drafting.
struct PlanStepView: View {
    let plan: WritingPlan
    @Binding var record: WritingRecord
    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("Step 1: Plan")
            Text(plan.topicPrompt)
                .font(Theme.font(.body, weight: .bold))
                .foregroundColor(Theme.ink)
            PlanField(placeholder: "My topic sentence", text: $record.planTopic)
            ForEach(0..<plan.detailCount, id: \.self) { i in
                PlanField(placeholder: "Detail \(i + 1)", text: Binding(
                    get: { record.planDetails.indices.contains(i) ? record.planDetails[i] : "" },
                    set: { value in
                        while record.planDetails.count <= i { record.planDetails.append("") }
                        record.planDetails[i] = value
                    }))
            }
            Button("Start my draft", action: onDone)
                .buttonStyle(PencilButtonStyle())
                .disabled(record.planTopic.isBlank)
        }
    }
}

private struct PlanField: View {
    let placeholder: String
    @Binding var text: String

    var body: some View {
        TextField(placeholder, text: $text)
            .font(Theme.font(.title3))
            .padding(.horizontal, 12)
            .frame(minHeight: Theme.tapSize)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.paper))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.rule, lineWidth: 2))
            .accessibilityLabel(placeholder)
    }
}
