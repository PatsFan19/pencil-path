import SwiftUI

/// Picks the view for a question type. Each view reports the child's first answer once through `onSubmit`.
struct QuestionBody: View {
    let question: Question
    let locked: Bool
    let onSubmit: (Bool) -> Void

    var body: some View {
        switch question.type {
        case .mc: MultipleChoiceQuestionView(q: question, onSubmit: onSubmit)
        case .tap: TapQuestionView(q: question, locked: locked, onSubmit: onSubmit)
        case .fix: TypedQuestionView(q: question, startText: question.sentence ?? "", locked: locked, onSubmit: onSubmit)
        case .combine: CombineQuestionView(q: question, locked: locked, onSubmit: onSubmit)
        case .order: OrderQuestionView(q: question, locked: locked, onSubmit: onSubmit)
        case .choose: ChooseQuestionView(q: question, locked: locked, onSubmit: onSubmit)
        }
    }
}

/// A sentence shown large, like a line written on the paper.
struct SentenceText: View {
    let text: String
    var body: some View {
        Text(text)
            .font(Theme.font(.title2))
            .foregroundColor(Theme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(Speaker.speakable(text))
    }
}

struct CheckButton: View {
    var enabled = true
    let action: () -> Void
    var body: some View {
        Button("Check", action: action)
            .buttonStyle(PencilButtonStyle())
            .disabled(!enabled)
            .accessibilityIdentifier("check")
    }
}

// MARK: - mc

struct MultipleChoiceQuestionView: View {
    let q: Question
    let onSubmit: (Bool) -> Void
    @State private var picked: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let s = q.sentence { SentenceText(text: s) }
            ForEach(Array((q.options ?? []).enumerated()), id: \.offset) { i, option in
                Button {
                    guard picked == nil else { return }
                    picked = i
                    onSubmit(AnswerChecker.checkMultipleChoice(q, picked: i))
                } label: {
                    Text(option).fixedSize(horizontal: false, vertical: true)
                }
                .buttonStyle(OptionButtonStyle(mark: mark(i)))
                .disabled(picked != nil)
                .accessibilityLabel(accessibility(i, option))
            }
        }
    }

    private func mark(_ i: Int) -> OptionButtonStyle.Mark {
        guard let picked else { return .none }
        if i == q.answerIndex { return .right }
        return i == picked ? .wrong : .none
    }

    private func accessibility(_ i: Int, _ option: String) -> String {
        let spoken = option == "." ? "period" : option == "?" ? "question mark" : option == "!" ? "exclamation point" : option
        guard picked != nil else { return spoken }
        if i == q.answerIndex { return "\(spoken), correct answer" }
        return i == picked ? "\(spoken), your answer" : spoken
    }
}

// MARK: - tap

struct TapQuestionView: View {
    let q: Question
    let locked: Bool
    let onSubmit: (Bool) -> Void
    @State private var selected: Set<Int> = []

    var body: some View {
        let words = q.tapWords
        let answer = Set(q.answerIndexes ?? [])
        VStack(alignment: .leading, spacing: 14) {
            FlowLayout(count: words.count) { i in
                Button {
                    guard !locked else { return }
                    if selected.contains(i) { selected.remove(i) } else { selected.insert(i) }
                } label: {
                    Text(words[i])
                        .font(Theme.font(.title2))
                        .foregroundColor(selected.contains(i) ? Theme.pencilInk : Theme.ink)
                        .padding(.horizontal, 12)
                        .frame(minWidth: 44, minHeight: Theme.tapSize)
                        .background(RoundedRectangle(cornerRadius: 10).fill(selected.contains(i) ? Theme.pencil : Theme.chip))
                        .overlay(tokenBorder(i, answer: answer))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(words[i])
                .accessibilityAddTraits(selected.contains(i) ? .isSelected : [])
                .accessibilityValue(locked && answer.contains(i) ? "correct word" : "")
            }
            if !locked {
                CheckButton(enabled: !selected.isEmpty) { onSubmit(AnswerChecker.checkTap(q, selected: selected)) }
            }
        }
    }

    @ViewBuilder private func tokenBorder(_ i: Int, answer: Set<Int>) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10)
        if locked && answer.contains(i) && selected.contains(i) {
            shape.strokeBorder(Theme.good, lineWidth: 3)
        } else if locked && answer.contains(i) {
            shape.strokeBorder(Theme.bad, style: StrokeStyle(lineWidth: 3, dash: [5]))   // missed
        } else if locked && selected.contains(i) {
            shape.strokeBorder(Theme.bad, lineWidth: 3)                                 // picked but not right
        } else {
            shape.strokeBorder(Color.clear, lineWidth: 0)
        }
    }
}

// MARK: - fix (and the text box shared with combine)

struct TypedQuestionView: View {
    let q: Question
    let startText: String
    let locked: Bool
    let onSubmit: (Bool) -> Void
    @State private var text: String

    init(q: Question, startText: String, locked: Bool, onSubmit: @escaping (Bool) -> Void) {
        self.q = q
        self.startText = startText
        self.locked = locked
        self.onSubmit = onSubmit
        _text = State(initialValue: startText)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            AnswerTextBox(text: $text, locked: locked, label: q.type == .fix ? "Your fixed sentence" : "Your new sentence")
            if !locked {
                CheckButton(enabled: !text.isBlank) { onSubmit(AnswerChecker.checkTyped(q, input: text)) }
            }
        }
    }
}

struct AnswerTextBox: View {
    @Binding var text: String
    let locked: Bool
    let label: String

    var body: some View {
        TextEditor(text: $text)
            .font(Theme.font(.title3))
            .foregroundColor(Theme.ink)
            .textInputAutocapitalization(.never)
            .disableAutocorrection(true)
            .clearTextEditorBackground()
            .frame(minHeight: 96)
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.paper))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.rule, lineWidth: 2))
            .disabled(locked)
            .accessibilityLabel(label)
            .accessibilityIdentifier("answerField")
    }
}

extension View {
    /// iOS 16+ hides TextEditor's own background this way; iOS 15 uses the UITextView appearance set at launch.
    @ViewBuilder func clearTextEditorBackground() -> some View {
        if #available(iOS 16.0, *) {
            scrollContentBackground(.hidden)
        } else {
            self
        }
    }
}

// MARK: - combine

struct CombineQuestionView: View {
    let q: Question
    let locked: Bool
    let onSubmit: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array((q.sentences ?? []).enumerated()), id: \.offset) { _, s in SentenceText(text: s) }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.chip))
            if let hint = q.hint {
                Label(hint, systemImage: "lightbulb.fill")
                    .font(Theme.font(.body, weight: .bold))
                    .foregroundColor(Theme.soft)
            }
            TypedQuestionView(q: q, startText: "", locked: locked, onSubmit: onSubmit)
        }
    }
}

// MARK: - order

struct OrderQuestionView: View {
    let q: Question
    let locked: Bool
    let onSubmit: (Bool) -> Void
    /// Item indexes in shuffled display order. Never starts already solved.
    @State private var pool: [Int]
    @State private var built: [Int] = []

    init(q: Question, locked: Bool, onSubmit: @escaping (Bool) -> Void) {
        self.q = q
        self.locked = locked
        self.onSubmit = onSubmit
        let n = q.items?.count ?? 0
        var order = Array(0..<n).shuffled()
        if n > 1 && order == Array(0..<n) { order.reverse() }
        _pool = State(initialValue: order)
    }

    var body: some View {
        let items = q.items ?? []
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                if built.isEmpty {
                    Text("Tap the sentences in order. They will line up here.")
                        .font(Theme.font(.body))
                        .foregroundColor(Theme.soft)
                        .padding(8)
                }
                ForEach(Array(built.enumerated()), id: \.element) { pos, i in
                    Button {
                        guard !locked else { return }
                        built.removeAll { $0 == i }
                    } label: {
                        (Text("\(pos + 1). ").bold() + Text(items[i])).fixedSize(horizontal: false, vertical: true)
                    }
                    .buttonStyle(OptionButtonStyle(mark: locked ? (i == pos ? .right : .wrong) : .none))
                    .accessibilityLabel("Step \(pos + 1): \(items[i])")
                    .accessibilityHint(locked ? "" : "Tap to take it back out")
                }
            }
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .topLeading)
            .padding(8)
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.rule, style: StrokeStyle(lineWidth: 2, dash: [6])))

            ForEach(pool.filter { !built.contains($0) }, id: \.self) { i in
                Button {
                    guard !locked else { return }
                    built.append(i)
                } label: {
                    Text(items[i]).fixedSize(horizontal: false, vertical: true)
                }
                .buttonStyle(OptionButtonStyle())
                .accessibilityHint("Adds it as step \(built.count + 1)")
            }

            if !locked {
                CheckButton(enabled: built.count == items.count) { onSubmit(AnswerChecker.checkOrder(q, built: built)) }
            }
        }
    }
}

// MARK: - choose

struct ChooseQuestionView: View {
    let q: Question
    let locked: Bool
    let onSubmit: (Bool) -> Void
    @State private var picks: [Int?]

    init(q: Question, locked: Bool, onSubmit: @escaping (Bool) -> Void) {
        self.q = q
        self.locked = locked
        self.onSubmit = onSubmit
        _picks = State(initialValue: Array(repeating: nil, count: q.blanks?.count ?? 0))
    }

    var body: some View {
        let blanks = q.blanks ?? []
        VStack(alignment: .leading, spacing: 14) {
            filledSentence
                .font(Theme.font(.title2))
                .foregroundColor(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(Speaker.speakable(AnswerChecker.filledSentence(q, picks: picks)))
            ForEach(Array(blanks.enumerated()), id: \.offset) { b, blank in
                VStack(alignment: .leading, spacing: 8) {
                    if blanks.count > 1 { Eyebrow("Blank \(b + 1)") }
                    FlowLayout(count: blank.options.count) { o in
                        Button(blank.options[o]) {
                            guard !locked else { return }
                            picks[b] = o
                        }
                        .buttonStyle(OptionButtonStyle(mark: mark(blank: b, option: o)))
                        .fixedSize()
                        .accessibilityAddTraits(picks[b] == o ? .isSelected : [])
                    }
                }
            }
            if !locked {
                CheckButton(enabled: !picks.contains(where: { $0 == nil })) { onSubmit(AnswerChecker.checkChoose(q, picks: picks)) }
            }
        }
    }

    /// The sentence with each blank shown as a line, or the picked word in bold and underlined.
    private var filledSentence: Text {
        let parts = (q.sentence ?? "").components(separatedBy: "___")
        let blanks = q.blanks ?? []
        var text = Text("")
        for (i, part) in parts.enumerated() {
            text = text + Text(part)
            guard i < parts.count - 1 else { break }
            if i < blanks.count, let p = picks[i], blanks[i].options.indices.contains(p) {
                text = text + Text(blanks[i].options[p]).bold().underline()
            } else {
                text = text + Text("______").foregroundColor(Theme.soft)
            }
        }
        return text
    }

    private func mark(blank b: Int, option o: Int) -> OptionButtonStyle.Mark {
        guard let blanks = q.blanks else { return .none }
        if locked {
            if o == blanks[b].answer { return .right }
            return picks[b] == o ? .wrong : .none
        }
        return picks[b] == o ? .selected : .none
    }
}
