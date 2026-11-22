# Pencil Path iOS: Build Plan (for review)

This plan answers the "Plan" section of [`ios-app-prompt.md`](ios-app-prompt.md). No app code is written yet.

## 1. Deployment target and oldest devices

**Toolchain on this Mac:** Xcode 26.6 (17F113), iOS 26.5 SDK. The SDK's recommended (lowest) deployment target is **iOS 15.0**. Building with the iOS 26 SDK also meets the App Store's current SDK requirement.

**Chosen target: iOS 15.0**, universal (iPhone + iPad).

| Oldest iPhones (and iPod) | Oldest iPads |
|---|---|
| iPhone 6s / 6s Plus | iPad Air 2 |
| iPhone SE (1st gen, 4-inch) | iPad mini 4 |
| iPhone 7 / 7 Plus | iPad (5th gen) |
| iPod touch (7th gen) | iPad Pro 9.7-inch and 12.9-inch (1st gen) |

How iOS 15 safety is enforced:
- The Swift compiler rejects any API newer than the deployment target unless it is inside `#available`, so the build itself catches mistakes.
- iOS 16+ APIs avoided or wrapped with fallbacks: `NavigationStack` → `NavigationView` with `.navigationViewStyle(.stack)`; `ShareLink` → `UIActivityViewController` wrapper; `ImageRenderer` → `UIGraphicsPDFRenderer`; `Grid`/`ViewThatFits`/`Layout` → `LazyVGrid`, size classes and `GeometryReader`; `.presentationDetents` not used; SwiftData/Observation not used (`ObservableObject` + `@Published` only).
- Fine on iOS 15: `@FocusState`, `.task`, `TextEditor`, `AttributedString`, `.font(.custom(_:size:relativeTo:))` for Dynamic Type.

**Simulator caveat:** only the iOS 26.5 runtime is installed, and iOS 26 can't run on iPhone SE (1st gen) or iPad Air 2. Testing those needs the iOS 15.5 simulator runtime (a several-GB download), which may not run on macOS 26. If it won't, the fallback is: iPad Slide Over on the iOS 26 runtime (320 pt wide, the same width as the 4-inch SE) for the narrowest layout, iPhone SE (3rd gen) for small iPhones, plus a real old device if you have one (see Questions).

## 2. Project structure

No third-party dependencies, and no XcodeGen. The project uses Xcode 16+ folder-synchronized groups, so adding a Swift or JSON file to a folder adds it to the build without editing the `.pbxproj`.

```
ios/
  PencilPath.xcodeproj
  README.md                       how to build, run tests, add lessons
  docs/content-schema.md          the JSON schema, field by field
  PencilPath/
    App/                          PencilPathApp, AppModel (ObservableObject), RootView
    Content/                      Codable models, ContentLibrary (loads bundled JSON),
                                  AnswerChecker, Scoring, WritingChecker, TextNormalizer
    Persistence/                  ProgressStore (Codable JSON in Application Support,
                                  atomic writes, versioned file), Profile, LessonResult
    Speech/                       Speaker (AVSpeechSynthesizer, slow kid-friendly rate)
    Design/                       Theme colors (light + dark), NotebookPaper background,
                                  fonts, buttons, StarRow, Reduce Motion helpers
    Features/
      Profiles/                   pick/create profile, avatar picker (6 max)
      Home/                       current week, stars, streak, Next Lesson, grade/unit map
      Practice/                   RuleView, QuestionView + one view per type
                                  (MC, Tap, Fix, Order, Choose, Combine), ResultView,
                                  UnitCelebration
      Writing/                    PlanStep (grades 4–5), editor, live checks,
                                  self-check list, drafts, "Read it back to me"
      Parent/                     ParentalGate, dashboard, writing viewer, reset,
                                  change grade, export (PDF/text via share sheet)
      Placement/                  10-question check per grade, suggestion
    Resources/
      Content/grade3/unit01.json … unit08.json  (same for grade4, grade5)
      Content/placement/grade3.json … grade5.json
      Fonts/                      Andika + Grandstander (both SIL Open Font License),
                                  subset to Latin to keep the bundle small
      Assets.xcassets             app icon, colors, avatar drawings (vector PDF)
      PrivacyInfo.xcprivacy
  PencilPathTests/                answer checking, scoring, persistence, writing checks,
                                  ContentValidatorTests (the content validator)
  PencilPathUITests/              one full lesson, one writing challenge
```

`index.html`, `README.md` and the GitHub Pages site stay as they are. A new `privacy.html` is added to the site root for the privacy policy.

**Progress storage:** one JSON file per device (`progress-v1.json`) holding profiles, and per profile: best stars and first-try wrong counts per lesson, writing drafts, streak dates and grade. Every record is keyed by stable content IDs, which makes iCloud sync possible later (for example via `NSUbiquitousKeyValueStore` or CloudKit) without changing the format.

## 2b. Content JSON schema (version 1)

One file per unit. IDs are stable and globally unique: `g3.u1.w1.d1.q3`.

```jsonc
{
  "schemaVersion": 1,
  "grade": 3,
  "unit": 1,
  "id": "g3.u1",
  "title": "Sentence Basics",
  "weeks": [
    {
      "id": "g3.u1.w1",
      "number": 1,                       // week number within the grade (1–32)
      "theme": "Capitals & End Marks",
      "lessons": [                       // exactly 3 practice days
        {
          "id": "g3.u1.w1.d1",
          "kind": "practice",            // "practice" | "review"
          "title": "Capital Letters",
          "standards": ["L.3.2"],
          "rule": "Every sentence starts with a capital letter. …",
          "examples": [ { "ok": true,  "text": "Sam and I like tacos." },
                        { "ok": false, "text": "sam and i like tacos." } ],
          "questions": [ /* exactly 6, see question types */ ]
        }
      ],
      "writing": {
        "id": "g3.u1.w1.write",
        "title": "My Weekend",
        "standards": ["W.3.3", "L.3.2"],
        "prompt": "Write about your weekend. …",
        "sample": "On Saturday I went to the park with Grandpa. …",
        "plan": null,                    // grades 4–5: { "topicPrompt": "...", "detailCount": 3 }
        "autoChecks": [
          { "label": "At least 3 sentences",    "kind": "minSentences", "value": 3 },
          { "label": "An asking sentence (?)",  "kind": "contains",     "text": "?" },
          { "label": "3 order words",           "kind": "countWords",
            "words": ["first","next","then","finally","last"], "min": 3 },
          { "label": "A list with commas",      "kind": "regex",        "pattern": "\\w+, \\w+" }
        ],
        "selfChecks": ["Every sentence starts with a capital letter.", "…"]
      },
      "review": null                     // week 4 of each unit: a lesson with kind "review"
    }
  ]
}
```

Always-on writing checks (built in, not in JSON, same as the web app): a sentence starting with a small letter, a small "i", and a missing final end mark.

**Question types.** Every question has `id`, `type`, `prompt`, `why`, and optional `reviewOf` (the lesson ID of an earlier skill, which marks spiral questions and feeds "skills that need practice").

| type | Fields | Checking |
|---|---|---|
| `mc` | `sentence?`, `options[]`, `answer` (index) | index equals `answer` |
| `tap` | `sentence`, `answer[]` (word indexes; words split on spaces) | selected set equals `answer` set |
| `fix` | `sentence` (pre-filled), `answers[]`, `pattern?` (ICU regex) | normalized input equals a normalized answer, or matches `pattern` |
| `order` | `items[]` in the correct order (≥ 3), shown shuffled | built order equals 0…n-1 |
| `choose` *(new)* | `sentence` with 1–3 `___` blanks, `blanks[]`: `{ options[], answer }` | every blank correct. Needed for confused words (to/too/two), modals and tenses, where one sentence can have more than one blank. |
| `combine` *(new)* | `sentences[]` (2–3), `hint?` ("Use because."), `answers[]`, `pattern?` | same as `fix`, but the field starts empty. Used for joining, combining and reducing sentences (L.3.1h, L.5.3a). |

Normalizing (for `fix` and `combine`): curly quotes become straight, runs of spaces become one, spaces before `. , ! ? ; :` are removed, ends are trimmed. Capitals are **not** ignored, because they are often the skill being tested.

**Scoring** is unchanged: first-try right answers, 6 = 3 stars, 4–5 = 2, 0–3 = 1. Best score is kept. A lesson "needs practice" if its best is 1 star or its latest attempt had 3+ wrong.

## 3. Scope and sequence

Each week: Days 1–3 practice (rule, examples, 6 questions, 1–2 of them spiral review from earlier weeks from Unit 2 on), Day 4 writing challenge. Week 4 of every unit adds a **Unit Review** (6 mixed questions). Standards marked * are grade 1–2 skills carried into grade 3 as review, tagged to the nearest grade 3 strand.

### Grade 3

| Wk | Unit | Theme | Day 1 | Day 2 | Day 3 | Day 4: Writing | Standards |
|---|---|---|---|---|---|---|---|
| 1 | 1 Sentence Basics | Capitals & End Marks | Capital Letters | End Marks | Special Names | My Weekend | L.3.2* |
| 2 | 1 | Word Jobs & Commas | Nouns and Verbs | Adjectives | Commas | My Favorite Food | L.3.1a, L.3.2* |
| 3 | 1 | Super Sentences | Complete Sentences | Fixing Run-ons | Joining Sentences | An Animal I Like | L.3.1h, L.3.1i |
| 4 | 1 | Powerful Paragraphs | Topic Sentences | Details That Belong | Order & Endings | How to Make a Snack · **Unit Review** | W.3.2a–d, W.3.4 |
| 5 | 2 Nouns Everywhere | Plural Nouns | Adding -s and -es | Nouns Ending in y | Nouns Ending in f and fe | My Collection | L.3.1b, L.3.2e |
| 6 | 2 | Irregular Plurals | Words That Change (man → men) | Words That Stay the Same (sheep, deer) | Which Plural? | A Visit to the Farm | L.3.1b |
| 7 | 2 | Abstract Nouns & Pronouns | Things You Can't Touch | Making Abstract Nouns (kind → kindness) | Pronouns Take a Noun's Place | What Kindness Looks Like | L.3.1a, L.3.1c, L.3.2e |
| 8 | 2 | Possessives | One Owner ('s) | Many Owners (s') | Plural or Possessive? | My Family's Favorite Things · **Unit Review** | L.3.2d |
| 9 | 3 Verbs and Time | Verbs and Adverbs | Action and Being Verbs | Adverbs That Tell How | Adverbs That Tell When and Where | Watch Me Move | L.3.1a |
| 10 | 3 | Regular Past Tense | Adding -ed | Doubling and Dropping (stopped, smiled) | Changing y to i (cried) | Yesterday at School | L.3.1d, L.3.2e |
| 11 | 3 | Irregular Past Tense | go, see, eat | bring, think, catch | Was or Were? | A Surprise I Had | L.3.1d |
| 12 | 3 | Past, Present, Future | Present Tense | Past Tense | Future Tense with *will* | Then, Now and Later · **Unit Review** | L.3.1e |
| 13 | 4 Agreement and Comparing | Subject-Verb Agreement | One or More? (runs/run) | is/are, was/were, has/have | Two Subjects with *and* | My Busy Family | L.3.1f |
| 14 | 4 | Pronoun Agreement | Pronouns That Match | Clear Pronouns | I or Me? | A Friend Who Helps | L.3.1a, L.3.1f |
| 15 | 4 | Comparing Adjectives | -er and -est | more and most | good, better, best | Two Pets Compared | L.3.1g |
| 16 | 4 | Comparing Adverbs | faster, fastest | more and most carefully | Adjective or Adverb? | The Great Race · **Unit Review** | L.3.1g, L.3.1a |
| 17 | 5 My Opinion Matters | Compound Sentences | and, but, or, so | Comma Before the Joining Word | Simple or Compound? | Rainy Day Choices | L.3.1h, L.3.1i |
| 18 | 5 | Complex Sentences | because, when, if | before, after, until | Simple, Compound or Complex? | My Morning Routine | L.3.1h, L.3.1i |
| 19 | 5 | Opinion Writing | Fact or Opinion? | Stating Your Opinion | Giving Reasons | The Best Pet | W.3.1a, W.3.1b |
| 20 | 5 | Opinion Writing | Linking Words (because, since, for example) | Strong Endings | Revising My Opinion | Should Recess Be Longer? · **Unit Review** | W.3.1c, W.3.1d, W.3.5 |
| 21 | 6 Facts and Letters | Titles and Addresses | Capitals in Titles | Commas in Addresses | Writing a Friendly Letter | A Letter to a Friend | L.3.2a, L.3.2b |
| 22 | 6 | Informative Writing | Introducing a Topic | Facts and Details | Grouping Related Facts | Three Facts About an Animal | W.3.2a, W.3.2b |
| 23 | 6 | Informative Writing | Linking Words (also, another, but) | Defining Words for Readers | Concluding Statements | How Plants Grow | W.3.2b–d |
| 24 | 6 | Words That Work | Talking vs. Writing | Choosing Exact Words | Editing Checklist | All About a Favorite Place · **Unit Review** | L.3.3a, L.3.3b, W.3.5 |
| 25 | 7 Story Time | Dialogue | Quotation Marks | Commas in Dialogue | Capitals and End Marks in Quotes | A Funny Conversation | L.3.2c |
| 26 | 7 | Narrative Writing | Characters and Setting | A Beginning That Hooks | Time-Order Words | The Lost Mitten | W.3.3a, W.3.3c |
| 27 | 7 | Narrative Writing | Dialogue in Stories | Showing Feelings | Writing an Ending | The Day the Power Went Out | W.3.3b, W.3.3d |
| 28 | 7 | Words for Effect | Strong Verbs (said → whispered) | Sense Words | Revising a Story | My Own Adventure Story · **Unit Review** | L.3.3a, W.3.5 |
| 29 | 8 Spelling and Year Review | Spelling with Endings | Adding -ing and -ed | y to i (cries, happiness) | -ful, -less and -ly | A Helpful Friend | L.3.2e |
| 30 | 8 | Spelling Patterns | Silent e and Vowel Teams | -ck/-k and -dge/-ge | Prefixes un-, re-, pre- | A Day I'd Like to Redo | L.3.2f |
| 31 | 8 | Year Review: Grammar | Nouns and Pronouns | Verbs and Tenses | Agreement and Comparing | A Letter to Next Year's Class | L.3.1 (mixed) |
| 32 | 8 | Year Review: Writing | Capitals and Commas | Dialogue and Possessives | Paragraph Power | My Best Writing (free choice) · **Unit Review** | L.3.2 (mixed), W.3.4, W.3.5 |

### Grade 4

Every Grade 4 writing challenge starts with the planning step (topic sentence + 3 details). Multi-paragraph pieces are chains of challenges (Plan → Draft → Final) linked with `continues`, so the child's work carries forward from week to week.

| Wk | Unit | Theme | Day 1 | Day 2 | Day 3 | Day 4: Writing | Standards |
|---|---|---|---|---|---|---|---|
| 1 | 1 Strong Sentences | Complete Sentences | Subjects and Predicates | Spotting Fragments | Fixing Fragments | A Place I Love | L.4.1f |
| 2 | 1 | Run-ons | Spotting Run-ons | Fixing with a Period | Fixing with a Comma and Conjunction | The Best Day of Summer | L.4.1f, L.4.2c |
| 3 | 1 | Compound Sentences | The FANBOYS Words | Comma Before the Conjunction | Compound or Not? | Morning vs. Night | L.4.2c |
| 4 | 1 | Capitalization | Proper Nouns Review | Places, Languages and Events | Titles of Books and Songs | A Holiday My Family Celebrates · **Unit Review** | L.4.2a |
| 5 | 2 Opinions with Reasons | Relative Pronouns | who, whom, whose | which and that | where, when, why | A Person Who Inspires Me | L.4.1a |
| 6 | 2 | Opinion Writing | Introducing an Opinion | Reasons with Facts and Details | Grouping Reasons into Paragraphs | Best Field Trip: Plan | W.4.1a, W.4.1b |
| 7 | 2 | Opinion Writing | Linking Words (for instance, in addition) | Concluding Section | Formal or Informal? | Best Field Trip: Draft | W.4.1c, W.4.1d, L.4.3c |
| 8 | 2 | Revising Opinions | Precise Nouns and Verbs | Revising for Stronger Reasons | Editing an Opinion Essay | Best Field Trip: Final · **Unit Review** | L.4.3a, W.4.5 |
| 9 | 3 Verbs in Time | Progressive Tenses | Present Progressive | Past Progressive | Future Progressive | Right Now in My House | L.4.1b |
| 10 | 3 | Modal Verbs | can and could | may and might | must, should, will | Rules for a Class Pet | L.4.1c |
| 11 | 3 | Choosing Verbs | Irregular Verbs Review | Simple or Progressive? | Helping Verbs | A Busy Morning | L.4.1b, L.3.1d |
| 12 | 3 | Informative Writing | Introducing a Topic | Grouping Information | Headings and Sections | How Something Works: Plan · **Unit Review** | W.4.2a |
| 13 | 4 Explain It | Developing a Topic | Facts and Definitions | Details and Examples | Using a Source | How Something Works: Draft | W.4.2b |
| 14 | 4 | Quotations | Quoting a Text | Commas with Quotations | "According to…" | Ocean Facts from a Passage | L.4.2b |
| 15 | 4 | Linking Ideas | Linking Words (another, for example) | Topic Words | Concluding Section | How Weather Works | W.4.2c–e |
| 16 | 4 | Revising Informative | Combining Choppy Sentences | Formal Language | Editing Checklist | How Something Works: Final · **Unit Review** | W.4.5, L.4.3c |
| 17 | 5 Painting with Words | Order of Adjectives | Number and Opinion First | Size, Age, Shape, Color | Origin, Material, Purpose | Describe a Treasure | L.4.1d |
| 18 | 5 | Prepositional Phrases | Prepositions | Prepositional Phrases | Phrases That Add Detail | A Map of My Room | L.4.1e |
| 19 | 5 | Precise Words | Precise Nouns | Vivid Verbs | Sensory Details | A Storm Is Coming | L.4.3a, W.4.3d |
| 20 | 5 | Narrative Setup | Narrator and Characters | Setting the Scene | Time Transitions | A Surprising Discovery: Plan · **Unit Review** | W.4.3a, W.4.3c |
| 21 | 6 Stories That Speak | Direct Speech | Quotation Marks Review | Commas Before and After Speech | Split Quotations | A Conversation with a Robot | L.4.2b |
| 22 | 6 | Narrative Writing | Dialogue That Moves the Story | Showing Reactions | Event Sequence | A Surprising Discovery: Draft | W.4.3b, W.4.3c |
| 23 | 6 | Narrative Writing | Punctuation for Effect | The Middle: Problem and Tries | Strong Conclusions | Lost in the Museum | L.4.3b, W.4.3e |
| 24 | 6 | Revising Stories | Show, Don't Tell | Character Voice | Editing Dialogue | A Surprising Discovery: Final · **Unit Review** | W.4.5, L.4.3c |
| 25 | 7 Tricky Words | Confused Words | to, too, two | there, their, they're | your/you're, its/it's | Packing for a Trip | L.4.1g |
| 26 | 7 | More Confused Words | hear/here, know/no | then/than, lose/loose | whose/who's, were/we're | A Note to a Neighbor | L.4.1g |
| 27 | 7 | Spelling | Prefixes and Suffixes | Tricky Words (because, friend, believe) | Homophone Hunt | A Recipe for a Good Day | L.4.2d |
| 28 | 7 | Formal Writing | Fragment or Sentence? | Run-on Repair | Formal Letters | A Letter to the Principal · **Unit Review** | L.4.1f, L.4.3c |
| 29 | 8 Year in Review | Punctuation Power | Commas Everywhere | Quotation Mark Review | End Marks for Effect | A Thrilling Moment | L.4.2b, L.4.2c, L.4.3b |
| 30 | 8 | Grammar Review | Relative Pronouns and Adverbs | Progressive and Modal Verbs | Adjective Order and Prepositions | The Best Thing I Learned | L.4.1 (mixed) |
| 31 | 8 | Writing Review | Opinion Check | Informative Check | Narrative Check | My Best Writing: Plan | W.4.1–W.4.3 |
| 32 | 8 | Final Edit | Capitals and Commas | Words and Spelling | Sentences | My Best Writing: Final · **Unit Review** | W.4.4, W.4.5 |

### Grade 5

| Wk | Unit | Theme | Day 1 | Day 2 | Day 3 | Day 4: Writing | Standards |
|---|---|---|---|---|---|---|---|
| 1 | 1 Words at Work | Conjunctions | Coordinating Conjunctions | Subordinating Conjunctions | Choosing the Best Conjunction | My Ideal Weekend | L.5.1a |
| 2 | 1 | Prepositions | Prepositions and Their Objects | Phrases as Details | Preposition or Adverb? | Directions to a Secret Spot | L.5.1a |
| 3 | 1 | Interjections | What Is an Interjection? | Punctuating Interjections | Parts of Speech Sort | A Comic Scene | L.5.1a |
| 4 | 1 | Correlative Conjunctions | either/or, neither/nor | both/and, not only/but also | whether/or and Matching Pairs | Two Choices · **Unit Review** | L.5.1e |
| 5 | 2 Opinion Essays | Commas in a Series | Commas Between Items | Series of Phrases | Avoiding Comma Mistakes | Three Things I'd Bring to Space | L.5.2a |
| 6 | 2 | Opinion Essays | A Clear Opinion | Logically Ordered Reasons | Supporting Reasons with Facts | Should Schools Have Gardens? (*plan*) | W.5.1a, W.5.1b |
| 7 | 2 | Opinion Essays | Linking Words (consequently, specifically) | Varying Transitions | Strong Conclusions | Should Schools Have Gardens? (draft) | W.5.1c, W.5.1d |
| 8 | 2 | Revising Opinions | Revising for Evidence | Revising Transitions | Editing | Should Schools Have Gardens? (final) · **Unit Review** | W.5.4, W.5.5 |
| 9 | 3 Perfect Tenses | Present Perfect | has/have + Past Participle | Irregular Past Participles | When to Use It | Things I Have Learned | L.5.1b |
| 10 | 3 | Past Perfect | had + Past Participle | Which Happened First? | Past Perfect in Stories | Before the Bell Rang | L.5.1b, L.5.1c |
| 11 | 3 | Future Perfect | will have + Past Participle | Planning Ahead | Perfect Tense Review | By the End of the Year | L.5.1b |
| 12 | 3 | Tense for Time and Sequence | Showing Time | Showing Sequence | States and Conditions | A Timeline of My Life · **Unit Review** | L.5.1c |
| 13 | 4 Informative Essays | Introductory Commas | After Introductory Words | After Introductory Phrases | After Introductory Clauses | My Morning, Step by Step | L.5.2b |
| 14 | 4 | Informative Essays | A Clear Focus | Grouping Information Logically | Headings and Formatting | A Natural Wonder (*plan*) | W.5.2a |
| 15 | 4 | Informative Essays | Facts, Definitions and Quotations | Linking Words (in contrast, especially) | Precise Language | A Natural Wonder (draft) | W.5.2b–d |
| 16 | 4 | Revising Informative | Strong Conclusions | Revising for Clarity | Editing | A Natural Wonder (final) · **Unit Review** | W.5.2e, W.5.5 |
| 17 | 5 Sentence Craft | Tense Shifts | Spotting Tense Shifts | Fixing Tense Shifts | Tense in a Paragraph | The Field Day Report | L.5.1d |
| 18 | 5 | Expanding Sentences | Adding Who, What, Where | Adding When, Why, How | Expanding Without Overloading | A Photo Story | L.5.3a |
| 19 | 5 | Combining Sentences | With Conjunctions | With Phrases | With who and which | Rewrite a Choppy Paragraph | L.5.3a |
| 20 | 5 | Reducing Sentences | Cutting Extra Words | Removing Repeats | Choosing the Best Version | Tighten It Up · **Unit Review** | L.5.3a |
| 21 | 6 Narratives | Commas That Talk | Yes and No | Tag Questions | Direct Address | A Conversation at Lunch | L.5.2c |
| 22 | 6 | Narrative Writing | Situation and Narrator | Dialogue and Description | Pacing | An Unexpected Visitor (*plan*) | W.5.3a, W.5.3b |
| 23 | 6 | Narrative Writing | Transitions for Time Shifts | Sensory Details and Precise Words | Conclusions That Follow | An Unexpected Visitor (draft) | W.5.3c–e |
| 24 | 6 | Voices in Stories | Dialect and Informal Speech | Formal and Informal Registers | Revising a Narrative | An Unexpected Visitor (final) · **Unit Review** | L.5.3b, W.5.5 |
| 25 | 7 Titles and Reviews | Titles of Works | Italics and Underlining (long works) | Quotation Marks (short works) | Capitalizing Titles | A Book I'd Recommend | L.5.2d |
| 26 | 7 | Spelling | Suffixes (-tion, -ous, -able) | Tricky Words | Homophones | Invent a Word | L.5.2e |
| 27 | 7 | Review Writing | Giving an Opinion About a Book | Summarizing Without Spoilers | Supporting with Examples | A Book or Show Review (*plan*) | W.5.1a, W.5.1b |
| 28 | 7 | Revising Reviews | Formal Review Language | Varying Sentence Beginnings | Editing | A Book or Show Review (final) · **Unit Review** | W.5.5, L.5.3a |
| 29 | 8 Polished Writer | Comma Review | Series and Introductory Commas | Yes/No, Tags, Direct Address | Commas in Dialogue | A Letter to a Future Fifth Grader | L.5.2a–c |
| 30 | 8 | Grammar Review | Conjunctions, Prepositions, Interjections | Perfect Tenses | Tense Shifts | My Proudest Moment | L.5.1 (mixed) |
| 31 | 8 | Writing Process | Planning | Drafting | Revising | Choose Your Form (*plan*) | W.5.4, W.5.5 |
| 32 | 8 | Final Edit | Sentence Craft Review | Titles and Punctuation Review | Final Edit | My Best Essay (final) · **Unit Review** | L.5.2, L.5.3, W.5.5 |

Book, show and song titles used in Grade 4 W4 and Grade 5 Unit 7 are invented (for example *The Moon Garden*), never real works.

**Content size:** 96 weeks × 3 days × 6 questions = 1,728 practice questions, plus 24 unit reviews (144 questions), 96 writing challenges and 3 placement checks (30 questions).

## 4. Decisions (plan approved 2026-11-16)

The recommended answers below were accepted with the plan:

- `DEVELOPMENT_TEAM` stays blank until a Team ID is provided; automatic signing is on.
- Kids Category age band: 9–11.
- Grade 3 Unit 1 is ported word-for-word in Milestone 1; spiral swaps for Weeks 2–4 come in Milestone 2.
- Unit Review: 6 questions, after the Week 4 writing challenge, starred like any lesson.
- Privacy policy: `privacy.html` at the site root (Milestone 5).
- Milestone 1 uses the system rounded font (allowed by the prompt; no bundle cost). Bundling Andika/Grandstander is optional for Milestone 5.

## Original questions

1. **Signing team ID.** No signing certificates are in this Mac's keychain, which is fine because Xcode automatic signing can create them. What is your 10-character Team ID? I'll set it as `DEVELOPMENT_TEAM` (or leave it blank for you to choose in Xcode).
2. **Kids Category age band.** App Store Connect lets a Kids Category app pick **one** age band, not two. Grades 3–5 are mostly ages 8–11, so I recommend **9–11**. Is that OK, or would you rather choose 6–8?
3. **Old-device testing.** May I download the iOS 15.5 simulator runtime (several GB) to try running the iPhone SE (1st gen) and iPad Air 2 simulators? Do you also have a real old iPhone or iPad to test on?
4. **Grade 3 Unit 1 spiral review.** I plan to port the existing 4 weeks word-for-word in Milestone 1. Then in Milestone 2, I'd swap one question per day in Weeks 2–4 for a spiral review question, keeping the rest unchanged. OK?
5. **Unit Review format.** I plan for it to appear after the Week 4 writing challenge as a 6-question review lesson, scored with stars like any other lesson. Would you like it longer (for example 10 questions)?
6. **Privacy policy page.** I plan to add `privacy.html` at the site root (https://patsfan19.github.io/pencil-path/privacy.html). `index.html` would not change. OK?
