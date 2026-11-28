# Pencil Path for iPhone and iPad

A native SwiftUI app for grades 3–5 writing practice. It works fully offline: no accounts, no network calls, no ads, no analytics, and no third-party code.

- **Minimum iOS:** 15.0 (iPhone 6s and SE 1st gen and later; iPad Air 2, iPad mini 4 and iPad 5th gen and later)
- **Built with:** Xcode 26.6
- **Bundle ID:** `com.example.pencilpath` (placeholder: change it before submitting)
- **Signing:** automatic, with `DEVELOPMENT_TEAM` left blank. Pick your team under Signing & Capabilities.

## Build and run

Open `ios/PencilPath.xcodeproj` in Xcode, choose a simulator and press Run. From the command line:

```sh
cd ios
xcodebuild -project PencilPath.xcodeproj -scheme PencilPath \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

That runs the unit tests (answer checking, scoring, progress saving, writing checks, the content validator, the parental gate, progress reports and placement) and the UI tests (a full lesson, a writing challenge, writing that carries forward, the parental gate, and Xcode's accessibility audit).

### Scripts

| Script | What it does |
|---|---|
| `scripts/validate-content.sh` | Checks every lesson and placement file. Run it after editing content. |
| `scripts/store-screenshots.sh` | Captures App Store screenshots on a 6.9-inch iPhone and a 13-inch iPad with a clean status bar. |
| `swift scripts/make-app-icon.swift <out.png>` | Redraws the 1024 × 1024 app icon. |

Launch arguments, useful for testing:

| Argument | Effect |
|---|---|
| `-uiTesting` | Starts from an empty, temporary progress file and turns off animations. |
| `-seedDemo` | Debug builds only. Adds a sample writer with a few stars, for screenshots. |

## Code layout

Code is organized by feature:

```
PencilPath/
  App/            app entry, root view (profile picker or home)
  Content/        Codable lesson models, ContentLibrary, AnswerChecker, Scoring,
                  WritingChecker, ContentValidator
  Persistence/    ProgressStore: JSON in Application Support, keyed by content IDs
  Speech/         "Read to me" with AVSpeechSynthesizer
  Design/         colors (light + dark), notebook paper, buttons, flow layout, avatars
  Features/
    Profiles/     pick or add a writer (up to 6)
    Home/         stars, streak, next lesson, every week of the grade
    Practice/     StepView, the lesson flow, one view per question type, unit celebration
    Writing/      writing challenge: plan step, editor, live checks, self-check list,
                  carry-forward from earlier challenges
    Placement/    optional 10-question check per grade that suggests a starting unit
    Parent/       parental gate, parent area (progress, needs practice, writing, settings),
                  progress report and PDF export
  Resources/      lesson JSON, asset catalog, PrivacyInfo.xcprivacy, and Fonts/ (Andika and
                  Grandstander, unmodified, under the SIL Open Font License; licenses included)
```

The Xcode project uses folder-synced groups. A new Swift or JSON file added to these folders is built automatically; no project-file edits needed.

### iOS 15 rules

The compiler blocks newer APIs unless they're wrapped in `#available`. Beyond that:

- Use `NavigationView` with `.navigationViewStyle(.stack)`, not `NavigationStack`.
- Use `ObservableObject` and `@Published`, not SwiftData or `@Observable`.
- Use `FlowLayout` (alignment guides), not the `Layout` protocol.

## Adding lessons

1. Read [`docs/content-schema.md`](docs/content-schema.md).
2. Copy an existing unit file in `PencilPath/Resources/Content/` and name it `g<grade>-u<NN>.json`, for example `g3-u02.json`.
3. Fill in 4 weeks. Each week has 3 practice days with exactly 6 questions each, plus a writing challenge. Week 4 also gets a 6-question unit review.
4. Run the validator and fix anything it reports:
   ```sh
   ios/scripts/validate-content.sh
   ```
5. Run the app. The new unit appears on the home screen for its grade.

Writing tips (to keep the web app's voice):

- Use short sentences, kind feedback, and a clear "why" for every answer.
- Use varied, everyday names and places. No brands, real public figures or copyrighted text.
- Add 1–2 spiral review questions per practice day from Unit 2 on, with `reviewOf` set to the earlier lesson.
- Never change an ID once it has shipped. Saved progress points to it.

## Parent area and placement

- **Parent area:** the "For grown-ups" button on the profile picker and home screen opens a parental gate. The gate asks a multiplication of two numbers from 12 to 19, written in words. Behind the gate, parents see progress per grade and skills that need practice (1 star, or 3+ wrong on the latest try). They can read their child's writing, change the grade, reset progress, delete a writer, and export a text or PDF summary through the share sheet.
- **Placement:** `placement-g3.json` to `placement-g5.json` each hold 10 questions, at least one per unit, taken from the unit reviews. The first unit with a missed question becomes the suggested start. It moves the home screen's "next lesson", and every lesson stays open.

## App Store

See [`../docs/app-store.md`](../docs/app-store.md) for the listing text, screenshot sizes, privacy answers, and the submission steps that need your Apple account. The privacy policy is [`../privacy.html`](../privacy.html).

## Progress and privacy

Progress is saved to `Application Support/PencilPath/progress-v1.json`. It holds profiles (name, grade, avatar), best stars per lesson, writing drafts and active days. Nothing leaves the device. Records are keyed by content IDs, so iCloud sync can be added later without changing the format.
