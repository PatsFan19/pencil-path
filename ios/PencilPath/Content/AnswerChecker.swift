import Foundation

/// Pure answer-checking logic for every question type. Views call these; tests cover them directly.
enum AnswerChecker {

    /// Makes typed answers comparable: curly quotes become straight, runs of spaces collapse,
    /// spaces before punctuation are dropped, and the ends are trimmed. Capitals are kept on purpose,
    /// because capital letters are often the skill being tested.
    static func normalize(_ text: String) -> String {
        var s = text
        for (curly, straight) in [("\u{2018}", "'"), ("\u{2019}", "'"), ("\u{201C}", "\""), ("\u{201D}", "\"")] {
            s = s.replacingOccurrences(of: curly, with: straight)
        }
        s = s.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        s = s.replacingOccurrences(of: " ([.,!?;:])", with: "$1", options: .regularExpression)
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func checkMultipleChoice(_ q: Question, picked: Int) -> Bool {
        picked == q.answerIndex
    }

    static func checkTap(_ q: Question, selected: Set<Int>) -> Bool {
        selected == Set(q.answerIndexes ?? [])
    }

    /// Used by `fix` and `combine`.
    static func checkTyped(_ q: Question, input: String) -> Bool {
        checkTyped(input: input, answers: q.answers ?? [], pattern: q.pattern)
    }

    static func checkTyped(input: String, answers: [String], pattern: String?) -> Bool {
        let value = normalize(input)
        if answers.contains(where: { normalize($0) == value }) { return true }
        if let pattern, let re = try? NSRegularExpression(pattern: pattern) {
            let range = NSRange(value.startIndex..., in: value)
            return re.firstMatch(in: value, range: range) != nil
        }
        return false
    }

    /// `built` holds item indexes in the order the child placed them. Items are stored in the right order.
    static func checkOrder(_ q: Question, built: [Int]) -> Bool {
        built == Array(0..<(q.items?.count ?? 0))
    }

    /// `picks[i]` is the option chosen for blank `i`, or nil if empty.
    static func checkChoose(_ q: Question, picks: [Int?]) -> Bool {
        guard let blanks = q.blanks, picks.count == blanks.count else { return false }
        return zip(blanks, picks).allSatisfy { $0.answer == $1 }
    }

    /// The correct answer as shown in "Not quite" feedback.
    static func correctAnswerText(_ q: Question) -> String {
        switch q.type {
        case .mc:
            guard let options = q.options, let a = q.answerIndex, options.indices.contains(a) else { return "" }
            return options[a]
        case .tap:
            let words = q.tapWords
            return (q.answerIndexes ?? []).filter { words.indices.contains($0) }
                .map { words[$0].trimmingCharacters(in: .punctuationCharacters) }
                .joined(separator: ", ")
        case .fix, .combine:
            return q.answers?.first ?? ""
        case .order:
            return (q.items ?? []).enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
        case .choose:
            return filledSentence(q, picks: (q.blanks ?? []).map { $0.answer })
        }
    }

    /// A `choose` sentence with each `___` replaced by the chosen word (or left as `___`).
    static func filledSentence(_ q: Question, picks: [Int?]) -> String {
        let parts = (q.sentence ?? "").components(separatedBy: "___")
        let blanks = q.blanks ?? []
        var out = ""
        for (i, part) in parts.enumerated() {
            out += part
            guard i < parts.count - 1 else { break }
            if i < blanks.count, i < picks.count, let p = picks[i], blanks[i].options.indices.contains(p) {
                out += blanks[i].options[p]
            } else {
                out += "___"
            }
        }
        return out
    }
}

enum Scoring {
    /// First-try right answers to stars: all right = 3, missing 1–2 = 2, otherwise 1.
    /// For 6 questions this is the web app's rule: 6 = 3 stars, 4–5 = 2, 0–3 = 1.
    static func stars(correct: Int, total: Int) -> Int {
        guard total > 0 else { return 1 }
        if correct >= total { return 3 }
        if correct >= total - 2 { return 2 }
        return 1
    }
}
