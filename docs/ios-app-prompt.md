# Build Pencil Path for iPhone and iPad (Grades 3–5)

## Context

Pencil Path is a writing-practice web app for elementary school students. The current version is one self-contained file, `index.html`, in the repo github.com/PatsFan19/pencil-path, published at https://patsfan19.github.io/pencil-path/. It covers 4 weeks of 3rd grade writing:

- Week 1: Capitals & End Marks
- Week 2: Word Jobs & Commas
- Week 3: Super Sentences
- Week 4: Powerful Paragraphs

Each week has 3 practice days and a Day 4 writing challenge. A practice day is a short rule with YES/NO examples, then 6 questions with instant feedback. Stars are earned for first-try answers: 6 right = 3 stars, 4–5 = 2, 0–3 = 1. The app uses four question types:

- `mc`: multiple choice
- `tap`: tap the words that answer the question, such as words that need capitals or the nouns
- `fix`: retype a sentence to correct it, accepting a list of correct answers or a regex
- `order`: put sentences in the right order

Writing challenges have a prompt, a sample answer, automatic checks (sentence count, end marks, small "i", required words), and a self-check list. There is also a "Read to me" text-to-speech button.

Read `index.html` first. Its lesson data (the `WEEKS` array), the question types, the scoring and the friendly, simple wording are the starting point for everything below.

## Goal

Turn Pencil Path into a native app on the Apple App Store for iPhone and iPad, and expand it into a full elementary writing curriculum for grades 3, 4 and 5. It must run well on older iPhones and iPads that families and schools still use.

## Technical requirements

**Platform and stack**
- Write it as a native SwiftUI app in one universal Xcode project for iPhone and iPad. Don't wrap the web page in a WebView: Apple tends to reject thin web wrappers, and a native app works better offline and with accessibility features.
- Use no third-party dependencies unless one is truly needed. If you add any, explain why.

**Older device support (high priority)**
- Use the lowest iOS deployment target the current Xcode release supports for App Store submission, aiming for **iOS 15**. iOS 15 covers devices like iPhone 6s, iPhone 7, iPhone SE (1st gen), iPad Air 2, iPad mini 4 and iPad (5th gen). Before you start, check what the installed Xcode allows. Tell me the target you chose and list the oldest iPhones and iPads it supports.
- Don't use APIs that need a newer iOS than the target unless they're wrapped in `#available` with a working fallback. In particular:
  - Use `NavigationView`, not `NavigationStack` (iOS 16).
  - Don't use SwiftData or the Observation framework (iOS 17).
  - Use `ObservableObject` / `@Published`.
- Keep the app light: small bundle, no heavy animation, fast launch on 2 GB RAM devices.

**Layout and accessibility**
- Support every iPhone screen size from the 4-inch iPhone SE (1st gen) up.
- Support every iPad size in portrait and landscape, including Split View and Slide Over on iPad.
- Use Dynamic Type, VoiceOver labels on every control, large tap targets (44pt minimum, bigger for kids), Dark Mode and Reduce Motion.

**Offline and privacy**
- The app works fully offline: no accounts, no network calls, no ads, no analytics, no tracking.
- Store progress on the device using Codable JSON in Application Support, or Core Data. Keep a design that could add iCloud sync later.

**Read to me**
- Use `AVSpeechSynthesizer` with a slower, kid-friendly rate.

## Curriculum

Model the curriculum on the Common Core State Standards for grades 3–5 Language (L.1 conventions of grammar and usage, L.2 capitalization, punctuation and spelling, L.3 knowledge of language) and Writing (W.1 opinion, W.2 informative, W.3 narrative, W.4–5 producing and revising writing). Tag each lesson with the standard codes it covers, such as `L.3.2a`.

**Structure**
- Grade → Unit → Week → Day.
- Each grade is a school-year path of 8 units × 4 weeks = 32 weeks.
- Each week keeps the current pattern: 3 practice days, each with a rule, examples and 6 questions, plus 1 writing challenge.
- Every 4th week ends with a short unit review that mixes skills from the whole unit.
- Spiral review: each practice day should include 1–2 questions on earlier skills.

**Grade 3**
- Keep the existing 4 weeks as Unit 1.
- Then cover:
  - Nouns: plural nouns, irregular plurals, abstract nouns.
  - Verbs: regular and irregular past tense; simple past, present and future tense.
  - Grammar: subject-verb agreement, pronoun-antecedent agreement, comparative and superlative adjectives and adverbs, coordinating and subordinating conjunctions; simple, compound and complex sentences.
  - Punctuation: commas in addresses, commas and quotation marks in dialogue, possessives.
  - Spelling patterns, and choosing words for effect.
  - Writing: opinion pieces with reasons and linking words, informative paragraphs with facts and a conclusion, and narratives with dialogue, order words and an ending.

**Grade 4**
- Grammar:
  - Relative pronouns and adverbs.
  - Progressive tenses.
  - Modal auxiliaries (can, may, must).
  - Order of adjectives.
  - Prepositional phrases.
  - Fixing fragments and run-ons.
  - Frequently confused words (to/too/two, there/their/they're).
- Capitalization and punctuation:
  - Capitalization rules.
  - Commas and quotation marks for direct speech and quotations.
  - Commas before coordinating conjunctions in compound sentences.
- Language:
  - Precise words, and punctuation for effect.
- Writing: multi-paragraph opinion, informative and narrative writing with an introduction, grouped ideas, transitions and a conclusion.

**Grade 5**
- Grammar:
  - Conjunctions, prepositions and interjections.
  - Perfect tenses.
  - Using verb tense for time and sequence; fixing wrong shifts in tense.
  - Correlative conjunctions (either/or, neither/nor).
- Punctuation:
  - Commas in a series.
  - Commas after introductory elements.
  - Commas with yes/no, tag questions and direct address.
  - Showing titles of works with underlining, quotation marks or italics.
- Language:
  - Expanding, combining and reducing sentences.
- Writing: multi-paragraph essays (opinion, informative, narrative) with a clear structure, evidence and examples, varied transitions and a strong conclusion. Planning and revising steps are built into the writing challenge.

**Content rules**
- Keep all lesson content in bundled JSON files, one per grade or unit, that follow a documented schema. Don't hard-code content in Swift. Port the existing `WEEKS` data from `index.html` into this format first.
- Keep the four existing question types and add only what the higher grades really need. Two likely additions:
  - Choose the correct word from a list for a blank.
  - Combine two sentences, checked like a `fix` question.
- For each new type, add a schema entry, a view and answer-checking logic.
- Writing challenges get grade-appropriate prompts, sample answers, automatic checks and self-check lists. Grades 4–5 also get a short planning step (a topic sentence plus 3 details) before drafting.
- Sentences and names should be age-appropriate, varied and inclusive. Use no brand names, real public figures or copyrighted text. Keep the tone of the original: short sentences, encouraging feedback, and a clear "why" for every answer.
- Build the curriculum in stages, and stop after each milestone so I can review samples (see the Plan section).

## App features

**Child profiles**
- Up to 6 child profiles per device, each with a name, a grade and an avatar chosen from built-in drawings (no photos).

**Home screen**
- Shows the child's current week, stars, a streak, and the "next lesson" button front and center.
- A child can switch grades or revisit any earlier lesson. Later lessons stay open, not locked, but the recommended path is clear.

**Practice flow**
- Keep the flow from the web app: rule → questions → stars → next lesson.
- Add a short celebration on unit completion that respects Reduce Motion.

**Writing challenge**
- A large text editor that's comfortable on iPad with a keyboard.
- Automatic checks as the child types, a self-check list, and saved drafts.
- A "Read it back to me" button that reads the child's own writing aloud.

**Parent area**
- Put the parent area behind a parental gate, such as a simple multiplication question or press-and-hold. Apple requires this for any settings, external links or purchases in Kids Category apps.
- Show progress for each child: stars, lessons completed, and skills that need practice, meaning lessons with 1 star or 3+ wrong answers.
- Let parents read their child's writing.
- Let parents reset progress, change a child's grade, and export a progress summary as a PDF or text through the share sheet.

**Placement**
- An optional 10-question placement check for each grade that suggests where to start.

**Design**
- Carry over the web app's look: ruled notebook paper with a red margin line, a pencil-yellow accent, and friendly rounded type (use a bundled open-license font such as Andika, or the system rounded font).

## App Store readiness

- **Kids Category:** follow the App Review Guidelines for the Kids Category and the COPPA requirements. Collect no data, include no third-party SDKs and no external links outside the parental gate. Target the 6–8 and 9–11 age bands.
- **Privacy:** include `PrivacyInfo.xcprivacy` declaring no data collection and any required-reason APIs used (UserDefaults, file timestamps). Draft a short privacy policy in plain language that I can host on the GitHub Pages site.
- **Assets:** app icon set, launch screen, and display name "Pencil Path".
- **Bundle ID:** use a placeholder like `com.example.pencilpath` that I'll change.
- **Store listing:** draft the App Store description, subtitle, keywords and "What's New" text, and list the screenshot sizes needed for iPhone and iPad.
- **Things only I can do:** I already have an Apple Developer Program membership and have published an app to the App Store before. Set the project up to use my existing signing team. List the steps that only I can do: creating the App Store Connect record, the privacy questionnaire, the age rating and Kids Category settings, and submission. Call out anything specific to Kids Category apps that differs from a regular submission.

## Quality

**Unit tests**
- Answer checking for every question type, including normalizing curly quotes and extra spaces.
- Star scoring.
- Progress saving and loading.
- Writing auto-checks.

**Content validator**
- Write a validator that runs as a unit test or script. It loads every JSON content file and fails if any of these is wrong:
  - The schema.
  - Every `mc` answer index is in range.
  - Every `tap` index points to a real word.
  - Every `order` question has at least 3 items.
  - Every lesson has exactly 6 questions.
  - Every question has a "why" explanation.
  - No question ID appears twice.

**UI tests**
- One full lesson and one writing challenge.

**Simulator checks**
- Run on the oldest supported iPhone and iPad simulators, plus a current large iPhone and a 13-inch iPad. Fix any layout clipping you find.

**Code**
- Keep the code organized by feature, with short comments where logic isn't obvious and a README explaining how to add lessons.

## Repo

- Work in the `pencil-path` repo.
- Put the iOS app in an `ios/` folder.
- Leave `index.html` and the GitHub Pages site working as they are.
- Commit in small, clearly described steps.

## Plan

Before writing code, reply with:

1. The deployment target you chose and the oldest supported devices.
2. The project structure and the content JSON schema.
3. The full grades 3–5 scope and sequence as a table: grade, unit, week, lesson titles, standards.
4. Any questions for me.

Wait for my OK, then build in these milestones, stopping after each one for review:

1. **App shell:** profiles, navigation, practice flow and writing flow, running on the existing 4 weeks of grade 3 content. Include tests and the content validator.
2. **Grade 3:** the full 32 weeks of content.
3. **Grade 4:** the full 32 weeks of content.
4. **Grade 5:** the full 32 weeks of content.
5. **Final features:** the parent area, placement checks, accessibility pass, older-device testing pass and App Store materials.

**Notes:** you need a Mac with a current Xcode to build and run iOS simulators. If anything here conflicts with current Apple guidelines or Xcode limits, tell me and suggest the closest alternative rather than guessing.
