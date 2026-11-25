# Pencil Path content schema (version 1)

All lessons live in `ios/PencilPath/Resources/Content/`, one file per unit, named `g<grade>-u<two-digit unit>.json` (for example `g3-u01.json`). Names must be unique because Xcode copies resources flat into the app. No content is hard-coded in Swift.

The validator (`ios/scripts/validate-content.sh`, or the `ContentValidatorTests` unit tests) enforces every rule marked **must**.

## IDs

IDs are stable and must be unique across all files. Saved progress is keyed by them, so **never reuse or renumber an ID after release**. Fix the text in place instead.

| Thing | ID pattern | Example |
|---|---|---|
| Unit | `g{grade}.u{unit}` | `g3.u1` |
| Week | `{unit}.w{1–4}` | `g3.u1.w2` |
| Practice day | `{week}.d{1–3}` | `g3.u1.w2.d3` |
| Unit review | `{week 4}.review` | `g3.u1.w4.review` |
| Writing challenge | `{week}.write` | `g3.u1.w2.write` |
| Question | `{lesson}.q{1–6}` | `g3.u1.w2.d3.q5` |

## Unit file

```jsonc
{
  "schemaVersion": 1,          // must be 1
  "grade": 3,                  // 3, 4 or 5
  "unit": 1,                   // 1–8
  "id": "g3.u1",
  "title": "Sentence Basics",
  "weeks": [ /* must be exactly 4 */ ]
}
```

## Week

| Field | Notes |
|---|---|
| `id`, `theme` | |
| `number` | Week within the grade, 1–32. Must equal `(unit − 1) × 4 + position`. |
| `lessons` | Exactly 3 practice days. |
| `writing` | The Day 4 writing challenge. |
| `review` | A lesson with `"kind": "review"` on week 4 of each unit; `null` on weeks 1–3. |

## Lesson (practice day or unit review)

| Field | Notes |
|---|---|
| `id`, `title` | |
| `kind` | `"practice"` or `"review"`. |
| `standards` | Common Core codes such as `"L.3.2a"`, `"W.4.1b"` (pattern `L|W . 3–5 . number [letter]`). |
| `rule` | The short rule shown first and read aloud. |
| `examples` | `[{ "ok": true, "text": "…" }]`: shown as YES/NO lines. At least one. |
| `questions` | Exactly 6. |

## Questions

Every question has `id`, `type`, `prompt` (the instruction) and `why` (the explanation shown after answering; **must** not be empty). The optional `reviewOf` is the ID of an *earlier* lesson; it marks a spiral review question and tells the parent area which skill it practices.

| `type` | Fields | Correct when |
|---|---|---|
| `mc` | `sentence?`, `options` (≥ 2, no repeats), `answer` (index) | the picked option is `answer` |
| `tap` | `sentence`, `answer` (array of word indexes) | the tapped words are exactly `answer` |
| `fix` | `sentence` (pre-filled, must not already be right), `answers`, `pattern?` | the typed text matches an answer or the pattern |
| `order` | `items` (≥ 3, in the correct order; shown shuffled) | the child's order is the listed order |
| `choose` | `sentence` with 1–3 `___`, `blanks: [{ "options": [...], "answer": n }]` (one per `___`) | every blank is right |
| `combine` | `sentences` (≥ 2), `hint?`, `answers`, `pattern?` | same as `fix`, but the box starts empty |

Notes:

- **tap** words are the sentence split on spaces, counting from 0, with punctuation attached: in `"The girl kicked the ball."`, word 4 is `ball.`.
- **Typed answers** are normalized before comparing: curly quotes become straight, extra spaces are removed (including before `. , ! ? ; :`), and the ends are trimmed. Capital letters are *not* ignored.
- **pattern** is an ICU regular expression (as used by `NSRegularExpression`), escaped for JSON. It **must** start with `^` and end with `$`, and every listed answer must match it. Use it for open answers like "add any WHO": `"^[A-Z][A-Za-z' ]* climbed the tall tree[.!]$"`.
- In a `choose` sentence, `___` (three underscores) marks a blank. In an `mc` sentence it's only display text, read aloud as "blank".

## Writing challenge

```jsonc
{
  "id": "g3.u1.w1.write",
  "title": "My Weekend",
  "standards": ["W.3.3", "L.3.2"],
  "prompt": "Write about your weekend. …",
  "sample": "On Saturday I went to the park. …",     // must pass its own autoChecks
  "plan": null,                                      // grades 4–5 must have one:
                                                     // { "topicPrompt": "Write your topic sentence.", "detailCount": 3 }
  "continues": "g4.u2.w2.write",                     // optional: builds on an earlier challenge (see below)
  "autoChecks": [ … ],                               // at least one
  "selfChecks": ["Every sentence starts with a capital letter.", "…"]
}
```

### Carry-forward (plan → draft → final)

A multi-week essay is written as a chain of challenges: one to plan, one to draft, and one to revise into a final. Set `continues` to the ID of the earlier challenge in the chain. The first time a child opens the later challenge, their plan and text from the earlier one are copied in, so they keep building instead of starting over. Work they've already saved in the later challenge is never replaced. Self-checks and "finished" start fresh.

`continues` **must** point to an earlier writing challenge in the same grade.

### autoChecks

| `kind` | Fields | Passes when |
|---|---|---|
| `minSentences` | `value` | at least `value` sentences (pieces between `. ! ?` that contain a letter) |
| `minWords` | `value` | at least `value` words |
| `minParagraphs` | `value` | at least `value` paragraphs (lines with writing on them; blank lines are skipped) |
| `contains` | `text` | the text contains `text` exactly |
| `countWords` | `words`, `min` | the listed words appear at least `min` times in total, as whole words, ignoring case |
| `regex` | `pattern` | the ICU regex matches anywhere |

Every check also has a `label`, shown with a check mark when it passes. These warnings are always on and need no JSON: a sentence starting with a small letter, a small "i", and a missing final end mark.

## Placement checks

One file per grade: `placement-g3.json`, `placement-g4.json`, `placement-g5.json`.

```jsonc
{
  "schemaVersion": 1,
  "grade": 3,
  "id": "p3",
  "title": "Grade 3 Placement Check",
  "items": [
    { "unit": 1, "question": { "id": "p3.q1", "type": "fix", … } },   // any question type, as above
    …                                                                  // exactly 10 items
  ]
}
```

Rules: exactly 10 items, in unit order, and every unit 1–8 must appear at least once. Question IDs are `p{grade}.q{n}`. After the check, the app suggests starting at the lowest unit with a missed question. If nothing was missed, it makes no suggestion.
