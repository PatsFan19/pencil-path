# Pencil Path: App Store Submission Guide

Everything for the App Store listing, plus the steps only you can do. Character counts were checked against Apple's limits.

## Listing text

**App name** (30 max, 20 used): `Pencil Path: Writing`. Plain "Pencil Path" was taken. The home screen still shows "Pencil Path".

**Subtitle** (30 max, 28 used): `Grammar practice, grades 3–5`

**Promotional text** (170 max, 160 used; can be changed any time without a new version):
> Short, friendly writing lessons for grades 3 to 5. Learn grammar, punctuation and spelling, then write real paragraphs, stories and essays. No ads, no accounts.

**Keywords** (100 max, 97 used; commas, no spaces; words already in the name or subtitle are left out because Apple searches those anyway):
`punctuation,spelling,kids,homeschool,essay,sentences,commas,capitals,ELA,paragraph,homework,story`

**Description** (4,000 max):

> Pencil Path turns writing practice into a short, friendly habit for kids in grades 3, 4 and 5.
>
> Each day takes about 15 minutes. Kids read a short rule with YES and NO examples, answer 6 questions with instant feedback and a clear "why", and earn up to 3 stars. Every fourth day is a writing challenge, where they put the week's skills to work.
>
> A FULL YEAR FOR EACH GRADE
> • 96 weeks of lessons across grades 3 to 5, built around the Common Core Language and Writing standards
> • Grammar: nouns, verbs and tenses, pronouns, adjectives and adverbs, conjunctions, prepositions and more
> • Punctuation and capitals: end marks, commas, quotation marks, apostrophes and titles
> • Spelling patterns, prefixes, suffixes and commonly confused words
> • Writing: opinion pieces, informative reports and stories, from single paragraphs to multi-paragraph essays
>
> REAL WRITING, STEP BY STEP
> • Writing challenges with built-in checks, a self-check list and a sample answer
> • Grades 4 and 5 plan first, then draft, then revise. Their work carries forward from week to week.
> • "Read it back to me" reads a child's own writing aloud so they can hear what to fix
>
> MADE FOR KIDS
> • Six question types, including tapping words, fixing sentences and putting steps in order
> • "Read to me" on every rule and question
> • Review questions mixed into every lesson so skills stick
> • An optional 10-question placement check suggests where to start
> • Up to 6 writers on one device, each with their own picture and progress
>
> FOR GROWN-UPS
> • A protected parent area shows stars, finished lessons and the skills that need more practice
> • Read your child's writing, change their grade, or reset progress
> • Export a progress summary as a PDF or text
>
> PRIVATE AND OFFLINE
> No ads. No accounts. No tracking. No internet needed. Everything stays on your device.
>
> Works on iPhone and iPad, including older models running iOS 15, with support for VoiceOver, Dynamic Type, Dark Mode and Reduce Motion.

**What's New in This Version** (version 1.0):
> Welcome to Pencil Path! A full year of writing practice for grades 3, 4 and 5, with placement checks, a parent area and progress you can export.

**Support URL:** `https://patsfan19.github.io/pencil-path/`
**Privacy Policy URL:** `https://patsfan19.github.io/pencil-path/privacy.html` (required for Kids Category apps)
**Copyright:** `2026 [your name]`

## Categories and age

- **Primary category:** Education
- **Kids Category:** Yes, age band **9–11**. Apple allows only one age band per app.
- **Age rating:** answer "None" or "No" to every content question. The app has no web access, no user-generated content shared with others, no ads and no purchases. The result should be the lowest rating (4+).

## Screenshots

App Store Connect currently needs one iPhone set and one iPad set. Smaller sizes are scaled from these.

| Display | Required size (portrait) | Captured on |
|---|---|---|
| iPhone with Dynamic Island, medium display (6.3-inch) | 1206 × 2622 | iPhone 17 Pro simulator (`iPhone17Pro-…` files) |
| iPhone 6.9-inch | 1320 × 2868 | iPhone 17 Pro Max simulator |
| iPad 13-inch | 2064 × 2752 | iPad Pro 13-inch (M5) simulator |
| iPhone 6.5-inch (if App Store Connect asks for it) | 1284 × 2778 | resized from the 6.9-inch set (`iPhone65-…` files) |

Run `ios/scripts/store-screenshots.sh`. It captures 4 screens (home, a lesson rule, a question with feedback, a writing challenge) on both devices with a clean 9:41 status bar, saved in `ios/store-screenshots/` (git-ignored). You can upload 1 to 10 per device. Consider adding the parent area and the placement check by hand if you want more.

## App Privacy ("nutrition label")

In App Store Connect → App Privacy, choose **Data Not Collected**. This matches `PrivacyInfo.xcprivacy` in the app, which declares:
- No tracking and no tracking domains
- No collected data types
- One required-reason API: file timestamps (`C617.1`, files inside the app's own container)

The app doesn't use UserDefaults, so no reason is declared for it.

## Steps only you can do

1. **Signing**
   - In Xcode, open `ios/PencilPath.xcodeproj`, select the **PencilPath** target → Signing & Capabilities, and choose your team. This sets `DEVELOPMENT_TEAM`.
   - Bundle ID: `io.github.patsfan19.pencilpath` (already set, with `.tests` and `.uitests` for the test targets).
2. **App Store Connect record**
   - My Apps → + → New App: iOS, name "Pencil Path: Writing", primary language English (U.S.), bundle ID `io.github.patsfan19.pencilpath`, and a SKU such as `pencilpath-ios`.
3. **Publish the privacy policy**
   - Commit and push `privacy.html`. Check that it loads at the URL above before you submit.
   - Contact: the policy points questions to the GitHub issues page, so no email is published. You can add an email later if you want one.
4. **App information**
   - Add the subtitle, the category, and **Kids → Ages 9–11**.
   - Add the privacy policy URL and the support URL.
5. **Privacy questionnaire**
   - Answer **Data Not Collected**.
6. **Age rating questionnaire**
   - Answer as above. Confirm "Made for Kids" is set to the 9–11 band.
7. **Pricing and availability**
   - Choose a price and the countries.
8. **Build and upload**
   - In Xcode, choose Any iOS Device → Product → Archive → Distribute App → App Store Connect.
   - Export compliance is already answered in the Info.plist (`ITSAppUsesNonExemptEncryption = NO`).
   - Optional: test with TestFlight first.
9. **Version page**
   - Paste the description, keywords, promotional text and What's New.
   - Upload the screenshots and select the build.
10. **Review notes**
   - Paste this note for the reviewer:
     > Pencil Path works fully offline with no accounts. The parent area opens from the "For grown-ups" button. It asks a multiplication question written in words (for example, "What is fourteen times seventeen?"), and you type the number. The parent area contains the only share sheet in the app (progress export).
11. **Submit for review.**

## How the Kids Category differs from a regular submission

- **Only one age band.** 5 and under, 6–8, or 9–11. It's hard to change later, and you can't easily move out of the Kids Category once you're in it.
- **A privacy policy URL is required**, and it must describe the app's data practices accurately.
- **No third-party analytics or advertising.** Not even "anonymous" analytics. Pencil Path has none.
- **Parental gate.** Links out of the app, purchases, and anything that leaves the app (like the share sheet) must be behind a gate a child can't easily pass. In Pencil Path, the only one is the progress export, which is inside the parent area.
- **No data sent to third parties**, and no requests for personal information beyond what the app needs. Pencil Path only stores a first name on the device.
- **Review is stricter.** Reviewers check the gate, the content and any outbound paths. The review note above helps them find the gate.
- **COPPA and similar laws** (like GDPR-K) apply to your app. Because nothing is collected or transmitted, there is nothing to consent to or delete on a server.

## Notes and known limits

- **Gate difficulty.** The gate asks for the product of two numbers from 12 to 19, written in words. Children in grades 3–5 learn multiplication, so a determined fifth grader with paper could solve it. This is the standard kind of gate Apple accepts. If you want it stricter, a press-and-hold step or three-digit numbers can be added.
- **Old-device testing.** The iOS 15 simulator can't be downloaded for Xcode 26 on this Mac, so the iPhone SE (1st gen) and iPad Air 2 weren't tested in a simulator. The Swift compiler rejects any API newer than iOS 15, and every layout was checked at the 320-point width of those devices and at the largest accessibility text size. Testing on a real old device before release is still recommended.
