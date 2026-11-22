import Foundation

/// Automatic checks shown under the writing editor, ported from the web app.
enum WritingChecker {

    /// Pieces between end marks that contain at least one letter.
    static func sentenceCount(_ text: String) -> Int {
        text.components(separatedBy: CharacterSet(charactersIn: ".!?"))
            .filter { $0.rangeOfCharacter(from: .letters) != nil }
            .count
    }

    /// Paragraphs are lines with writing on them. Kids start a new paragraph by pressing return,
    /// with or without a blank line between, so blank lines are simply skipped.
    static func paragraphCount(_ raw: String) -> Int {
        raw.components(separatedBy: .newlines).filter { $0.rangeOfCharacter(from: .letters) != nil }.count
    }

    static func wordCount(_ text: String) -> Int {
        text.split(whereSeparator: { $0.isWhitespace }).filter { $0.contains(where: { $0.isLetter }) }.count
    }

    /// How many times any of `words` appears as a whole word, ignoring case.
    static func countWords(_ words: [String], in text: String) -> Int {
        guard !words.isEmpty else { return 0 }
        let alternatives = words.map(NSRegularExpression.escapedPattern(for:)).joined(separator: "|")
        return matches("\\b(\(alternatives))\\b", in: text, caseInsensitive: true)
    }

    static func passes(_ check: AutoCheck, text raw: String) -> Bool {
        let text = AnswerChecker.normalize(raw)
        switch check.kind {
        case .minSentences: return sentenceCount(text) >= (check.value ?? 1)
        case .minWords: return wordCount(text) >= (check.value ?? 1)
        case .minParagraphs: return paragraphCount(raw) >= (check.value ?? 1)
        case .contains: return text.contains(check.text ?? "")
        case .countWords: return countWords(check.words ?? [], in: text) >= (check.min ?? 1)
        case .regex: return matches(check.pattern ?? "", in: text) > 0
        }
    }

    /// Always-on gentle warnings: small letter at a sentence start, small "i", missing final end mark.
    static func warnings(_ raw: String) -> [String] {
        let text = AnswerChecker.normalize(raw)
        guard !text.isEmpty else { return [] }
        var out: [String] = []
        let lowStarts = matches("(^|[.!?]\\s+)[a-z]", in: text)
        if lowStarts > 0 {
            out.append(lowStarts == 1 ? "1 sentence starts with a small letter" : "\(lowStarts) sentences start with a small letter")
        }
        if matches("(^|[^A-Za-z'])i('m|'ll|'ve|'d)?(?![A-Za-z])", in: text) > 0 {
            out.append("Look for a small 'i' that should be 'I'")
        }
        if matches("[.!?][\"']?$", in: text) == 0 && !endsWithSignature(raw) {
            out.append("The last sentence needs an end mark")
        }
        return out
    }

    /// A letter ends with a closing and a name ("Love,\nNia"), which needs no end mark:
    /// the last line is 1–3 words and the line before it ends with a comma.
    static func endsWithSignature(_ raw: String) -> Bool {
        let lines = raw.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard lines.count >= 2, let last = lines.last else { return false }
        let wordsInLast = last.split(separator: " ").count
        return (1...3).contains(wordsInLast) && lines[lines.count - 2].hasSuffix(",")
    }

    private static func matches(_ pattern: String, in text: String, caseInsensitive: Bool = false) -> Int {
        guard let re = try? NSRegularExpression(pattern: pattern, options: caseInsensitive ? [.caseInsensitive] : []) else { return 0 }
        return re.numberOfMatches(in: text, range: NSRange(text.startIndex..., in: text))
    }
}
