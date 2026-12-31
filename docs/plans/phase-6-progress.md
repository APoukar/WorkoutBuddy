# Phase 6 — Progress charts and personal records

## Context
`FEATURES.md` §7 phase 6 is **F7 — per-exercise progress charts** and **F8 — personal records**. The Progress tab is still a "Coming soon" placeholder in `RootTabView`. Earlier phases left hooks: the summary's "New Records" place (`SessionSummaryView`, comment), PR detection in `SessionLibrary.finalize`, record recalculation in `HistoryLibrary.delete`, and `SessionDetailContent.Section.exerciseID` for the link to the progress screen. Everything needed is already stored (done sets with actual reps and kg, per session, per exercise reference).

**Where:** branch `phase-6-progress`, created from `phase-5-history` (e6dea54) while PR APoukar/WorkoutBuddy#7 runs CI. Fixes for #7 land on `phase-5-history` and are merged into this branch. The phase 6 PR targets `main` once #7 is merged.

**User's decisions (2026-11-14):**
- The first time an exercise is done sets the **baseline**; it isn't a "new record" (not in the summary, no badge). The progress screen's Records section still shows those bests with their date.
- The session detail opens an exercise's progress through a **"Show Progress" row** at the end of each exercise section.
- The charts open on **3M**.
- Every architect finding accepted as recommended (log at the end).

**Status:** Implementation, independent reviews and local verification are complete through step 10. The user passed both manual checkpoints. Step 11 records the final F7/F8 behavior in `FEATURES.md` and the handoff below. Phase 6 closes when the phase pull request to `main` passes CI. The next phase is export (F9).

## Parts and sessions
Like phases 4 and 5, two parts, one after the other:
- **Part A — records (steps 1–5):** record rules, the history read, the summary's New Records, the detail badges, then the user's manual check.
- **Part B — progress (steps 6–11), fresh session:** progress rules, the exercise progress screen with charts, the Progress tab and the detail link, the user's manual check, UI tests, wrap-up.

## Workflow

Follow `AGENTS.md` for Codex implementation, independent review and commit approval. Steps marked **(user)** are manual checks.

Run the step’s added or changed unit suites on iPhone 17 / iOS 27.0 and build Release where specified. Keep full unit and UI runs on GitHub CI. Use iPhone 17e for simulator runtime checks to protect the user’s manual test data. Keep the three UI test iterations required by step 10. For `gh` and `git`, use `PATH="/usr/bin:$PATH"`.

## Scope
- **In scope:** F8 (the four records per exercise, detection, the summary's "New Records", badges in the session detail, recalculation after a delete); F7 (the Progress tab list with groups and search, the exercise progress screen with three charts, the time range, the Records section, the link from the session detail); a UI-testing scenario and UI tests.
- **Out of scope:** "last time" hints during a session (§5); reps-only records for bodyweight exercises (not in the spec); chart visual polish, including a y axis that doesn't start at 0 (the UI tidying session); export (phase 7).

## Decisions
- **Records are derived, never stored.** They're computed from the finished sessions (`HistoryLibrary.finishedDescriptor()`, the one definition of history) whenever they're shown. No new model, no schema change, and "recalculated if a session is deleted" (F8) holds by construction: after a delete, every screen recomputes. So `SessionLibrary.finalize` and `HistoryLibrary.delete` need no record code; their "Phase 6" comments are replaced by a note saying records are derived. Scale is one person's history (hundreds of sessions), computed in memory.
- **The four records** (F8), per exercise (keyed by the exercise ID, archived exercises included), from **done** sets only, with each set's actual reps and kg:
  - heaviest weight: max kg;
  - best estimated 1RM: max of Epley `kg × (1 + reps / 30)` over the sets (as the spec says, also for 1 rep);
  - best single-set volume: max of reps × kg;
  - best session volume: Σ reps × kg of that exercise in one session.
  - A value of **0 never counts** (Bodyweight sets have no weight records).
- **One rounding rule** (finding 5): `RecordRules.rounded(_:)` = `(x * 10).rounded(.toNearestOrEven) / 10`, the same half-to-even rounding as `Formatters.kg`'s number style. It's used for comparing, for finding the first set that reaches the best, and for the value passed to display, so "54.2 kg" can never beat a shown "54.3 kg" (Epley values ending in .x5 are common on the 0.5 kg grid, e.g. 52.5 × 1 rep = 54.25, which as a `Double` rounds to 54.3). **Every displayed or spoken record value, chart point and Records row is formatted from the rounded value, never the raw one** (step 1 review: the formatter rounds a raw double slightly differently, e.g. 13.5 × 3 reps reads "14.9" raw but rounds to 14.8).
- **What "earlier" means — one rule everywhere** (finding 3): session A is earlier than B when `A.startedAt < B.startedAt`, or the starts are equal and A's ID sorts first (the tie-break of `HistoryRules.sessions(on:)`). The summary and the detail both compare a session against the performances **earlier than it**, so the summary's records are exactly the badges the session gets after Save.
- **What "new record" means:** a session sets a record for an exercise when its (rounded) best value is **strictly greater** than the best of every earlier finished session of that exercise. With no earlier session that has a value > 0 it's the baseline, not a record (user's decision). Ties don't count. Within a session, the badge for a set-level record goes to the **first** set that reaches the session's best value. The date of a record (Records section) is the **first** session that reached the best value.
- **Badges are "a record when it was set":** a later, better session doesn't remove an older session's badge. Deleting a session can add or move badges in later sessions (that's the recalculation).
- **Pure core** (`nonisolated`, tested without SwiftData): `ExercisePerformance` (exercise ID, session ID, `startedAt`, the done sets as `(setID, reps, kg)`), `RecordKind` (the four kinds, in spec order), `RecordRules`:
  - **one builder** (finding 2): `ExercisePerformance.performances(of: SessionSnapshot, sessionID:)` — one performance per exercise with at least one done set and a known exercise ID. `RecordsLibrary` uses it through `SessionLibrary.snapshot(of:)`; the summary uses it on its live snapshot. No second way of turning sets into performances;
  - `epley(reps:kg:)`, `rounded(_:)`, per-performance metrics (max weight, best 1RM, best set volume, session volume, and which set holds each);
  - `bests(of:)` → the current best per kind with the date of the first session that reached it (Records section);
  - `newRecords(in:among:)` → the kinds a performance beats, comparing only against the performances earlier than it (summary);
  - `badges(for sessionID:in:)` → per set ID the set-level kinds, and per exercise whether session volume is a record (detail).
- **Reading history:** `RecordsLibrary` (`@MainActor` struct with a `ModelContext`): `performances(exerciseIDs:)` — the `ExercisePerformance`s of the finished sessions, optionally only for the given exercises (the detail asks only for its own exercises; finding 2). Fetch failures are logged (`ErrorLogging`, category `"progress"`) and give an empty result, so records just don't show.
- **Summary "New Records"** (F5): a section after the counts, only when there's at least one: one row per record, "Bench Press" / "Heaviest weight · 70 kg" (exercise order, then kind order), a `trophy` symbol, one VoiceOver element ("New record, Bench Press, heaviest weight, 70 kilograms"). `SessionSummaryContent` gets the rows, built from the live snapshot (through the shared builder), the history performances and the names. **`ActiveSessionView` loads the history performances once, in `.task` when it appears** (finding 3): history can't change while the full-screen workout is up, and this also covers a recovery that opens straight on the summary. Review edits on the summary update the rows live (the snapshot changes, the history doesn't). Not shown for a summary that can't be saved.
- **Detail badges** (F6): `SessionDetailContent.SetRow` gets the record kinds of that set, and `Section` whether its session volume is a record. The row shows a small "PR" capsule with `trophy.fill` (text, not colour alone); VoiceOver adds ", personal record: heaviest weight, best estimated one-rep max". The session-volume record shows as a line under the section's last set row ("Session volume record · 1,150 kg"). `SessionDetailView` builds the badges together with its content, from `RecordsLibrary.performances(exerciseIDs:)` for its own exercises only, and doesn't rebuild them on every `onAppear` (e.g. coming back from Show Progress) unless the content itself is rebuilt (finding 2).
- **Record texts** (`RecordMessages`, pure): "Heaviest weight", "Best estimated 1RM" ("Est. 1RM" where short), "Best set volume", "Best session volume"; values "86.7 kg" in the `Formatters.volume` style (never "Bodyweight": a record value is always > 0); **spoken forms say "best estimated one-rep max"**, never "1RM" (finding 10), with `Formatters.spokenKilograms`; dates with `Formatters.shortDate`.
- **Deriving in the views** (finding 2): both progress views keep a `@Query(HistoryLibrary.finishedDescriptor())` only as a change signal, and derive their data into `@State` in `.task(id:)` keyed on the finished sessions' IDs (saved sessions never change, so the IDs are a complete key). So a save or a delete elsewhere refreshes them; saves of a running workout (still `inProgress`) and search keystrokes don't re-walk history. Search filters the derived list in `body`.
- **Progress tab** (F7): `ProgressTabView` (not `ProgressView`, which is a SwiftUI type) with its own `NavigationStack` and route enum. Lists the exercises with ≥ 1 done set in a finished session (archived ones too: their history counts), grouped by muscle group with search, through the existing `ExerciseGrouping.grouped(_:matching:)`. Each row: the name and the last session date; an **archived** exercise gets a small secondary "Archived" line, so it can be told from an active one with the same name (finding 11). Empty: "No progress yet" / "Complete a workout to see your progress here." Search with no match: `ContentUnavailableView.search`.
- **Exercise progress screen:** `ExerciseProgressView(exerciseID:)`, title the exercise name (looked up by ID, unfiltered; "Exercise Not Found" if missing):
  - A segmented picker **1M · 3M · 6M · 1Y · All**, default **3M** (user's decision), in `@State`. A range starts at the **start of the day** `n` months back (`startOfDay(for: date(byAdding: .month, value: -n, to: now))`, finding 1), so a session from the same calendar day last month is in 1M all day long. A pure tested function.
  - Under the picker a visible summary line for the range, e.g. "3 workouts" (the HIG's descriptive headline; the UI test checks it; finding 6).
  - Three Swift Charts, one per metric (**Max weight**, **Total volume**, **Estimated 1RM**), each with its title above it as a header (finding 6); one point per session in range (`LineMark` + `PointMark`, x = session start, y = kg), y axis in kg. One point still draws. **The x axis spans the selected range** (`.chartXScale(domain: rangeStart...now)`; for All, from the first session), so switching ranges visibly changes the chart (finding 7). A range with no sessions shows "No workouts in this period" instead of the charts.
  - Charts are accessible: each point has a label (the date) and value ("62.5 kilograms"); the `LineMark` is `.accessibilityHidden(true)` so each session is read once, not twice (finding 6). Swift Charts' Audio Graph comes with it.
  - **Records** section: the four kinds with value and date ("Heaviest weight · 70 kg · Nov 14, 2026"), always across all time (not filtered by range); a kind with no value > 0 reads "No record yet".
  - Bodyweight-only exercises still list (they have completed sets); their weight charts are flat at 0, accepted for v1.
- **Link from the session detail:** a "Show Progress" `NavigationLink` row (chevron) at the end of each exercise section whose exercise is listed on the Progress tab (at least one performance in any finished session, not necessarily this one; finding 9). Its accessibility label names the exercise ("Show Bench Press progress") and it has a UI-test identifier. `HistoryRoute` gets `.exercise(UUID)`; both it and the progress tab's route lead to `ExerciseProgressView`.
- **Folder layout:** `WorkoutBuddy/Features/Progress/`: `ExercisePerformance`, `RecordKind`, `RecordRules`, `RecordsLibrary`, `RecordMessages`, `ProgressRules`, `ProgressMessages`, `ExerciseProgressContent`, `ProgressTabView`, `ExerciseProgressView`, `ProgressPreviewData`. Tests mirror it in `WorkoutBuddyTests/Features/Progress/`.

## Reuse
`HistoryLibrary.finishedDescriptor()`; `SessionLibrary.snapshot(of:)` / `exerciseNames(of:)` and `SessionSnapshot.Entry`; `SessionStats` volume rule; `Formatters.kg` / `volume` / `spokenKilograms` / `shortDate`; `ExerciseGrouping.grouped`; `ExerciseLibrary` ID lookup semantics (never filtered); the `HistoryRoute` / ID-only navigation pattern; the tie-break of `HistoryRules.sessions(on:)`; `ErrorLogging`, `.errorAlert`; `HistoryPreviewData` and `SessionFixture`; the `UITestingScenario.history` seeding helpers, `UITestingContract` and `skipNearMidnight` in the UI tests.

## Steps

### Part A — records

**Step 1 — Record rules**
- `ExercisePerformance` (with the shared builder from a `SessionSnapshot`), `RecordKind`, `RecordRules` as in Decisions (pure, `nonisolated`).
- Tests (`RecordRulesTests`, `ExercisePerformanceTests`): the builder (done sets only, actual values, an exercise with only skipped sets or no ID gives none, exercises kept apart); Epley values (10 × 60 = 80, 1 × 100 = 103.3); `rounded` half-to-even (54.25 → 54.2, 54.35 → 54.4) and a comparison case around it; each metric and which set holds it; Bodyweight and 0-kg sets never count; strictly greater vs tie; first performance is the baseline; "earlier" with equal starts uses the ID tie-break; a later session beating only some kinds; badges on the first set reaching the best; a record's date is the first session reaching it; badges stay on an older session after a later better one; removing an earlier performance moves a badge to a later session (the delete recalculation); two exercises with the same name but different IDs kept apart.

**Step 2 — Reading history**
- `RecordsLibrary` as in Decisions; the `SessionLibrary.finalize` and `HistoryLibrary.delete` comments updated.
- Tests (`RecordsLibraryTests`, in-memory container, `SessionFixture`): in-progress sessions excluded; the `exerciseIDs` filter; archived exercise and soft-deleted template included; after `HistoryLibrary.delete` the performance is gone.

**Step 3 — Summary "New Records"**
- `RecordMessages`; `SessionSummaryContent` gains the record rows; `SessionSummaryView` shows the section where the comment is; `ActiveSessionView` loads the history performances in `.task`.
- Tests (`RecordMessagesTests`, `SessionSummaryContentTests` extended): no section without history (baseline); one heavier set gives heaviest weight + 1RM + set volume + session volume rows in order; ties give none; Bodyweight gives none; a can't-save summary gives none; a history session that started after the summarised one isn't compared against; `en_US` and Czech decimal; spoken forms with "one-rep max".
- Previews with records; Release build.

**Step 4 — Detail badges**
- `SessionDetailContent` per-set kinds and the section's session-volume flag; `SessionDetailView` builds them with its content and shows the "PR" capsule and the session-volume line.
- Tests (`SessionDetailContentTests` extended): badge on the right set; spoken text with the kinds; session-volume line; no badge in the first session of an exercise.
- `HistoryPreviewData` gains a session with records; **`HistoryPreviewDataTests` updated and run** (it counts the sessions and days; finding 8). Release build.
- **Runtime check by the code reviewer** (iPhone 17e / iOS 27, the `history` scenario): today's first session shows the session-volume record for Bench Press, the second one (a tie) none; finish a heavier workout → summary lists the records → Save → its detail shows the same records as badges; delete it → the earlier badges are back as before.

**Step 5 — Part A manual check (user)** — iPhone 17 / iOS 27 simulator; list under Verification. Findings become step 5b fixes.

**Step 5b — Records Achieved in History** (requested after manual testing)
- Show a Records Achieved section after all exercises only when the session earned records. Share the Summary's presentation, formatting, order and accessibility. Keep New Records in Summary, the PR badges and the exercise volume line.
- Use the already loaded history to show records earned at the time, including those later beaten. Test names, values, baseline, ties and later performances.
- Run the detail, preview, record messages and summary content suites, build Release and verify the saved 70 kg workout and a tie on iPhone 17e. Show the user the screenshot before committing.

### Part B — progress (fresh session)

**Step 6 — Progress rules and texts**
- `ProgressRules` (pure): the exercise list's input (exercise IDs with ≥ 1 performance, their last date); chart points per metric from performances; the range start (start of day) for 1M / 3M / 6M / 1Y / All, the filter (inclusive) and the x domain; `ExerciseProgressContent` (points, the "N workouts" line, record rows, empty flags); `ProgressMessages`.
- Tests (`ProgressRulesTests`, `ExerciseProgressContentTests`): one point per session; Bodyweight points at 0; range boundaries (a session late on the same calendar day n months back is included, the 31st → the 30th/28th, DST); the x domain for All starts at the first session; empty range; the Records rows always all-time, "No record yet" for a 0-only kind; "1 workout" / "3 workouts"; texts in `en_US` and Czech.

**Step 7 — Exercise progress screen** (finding 4: split, screen first)
- `ExerciseProgressView(exerciseID:)`: the range picker, the summary line, three titled charts with the x domain and accessibility as in Decisions, the Records section, "Exercise Not Found", deriving in `.task(id:)`.
- `ProgressPreviewData`. Previews: several months of data, one session, empty range, a Bodyweight exercise, accessibility size, dark mode. Release build.

**Step 8 — Progress tab and the detail link**
- `ProgressTabView` (list, groups, search, the Archived line, empty states, deriving in `.task(id:)`), its route to `ExerciseProgressView`; `RootTabView` uses it instead of the placeholder. `HistoryRoute.exercise(UUID)` and the "Show Progress" row in `SessionDetailView` (label with the exercise name, identifier).
- Previews: data (with an archived duplicate name), empty, accessibility size. Release build.
- **Runtime check by the code reviewer** (iPhone 17e, the `history` scenario): Progress lists Bench Press and Overhead Press under their groups, search filters; Bench Press → three charts at 3M with "3 workouts", All shows the same sessions with the axis starting at the first session; Records with dates; detail → Show Progress opens the same screen; delete a session in History while the Progress screen is open in its tab → the list and charts follow; archive Bench Press → still listed with "Archived".

**Step 9 — Part B manual check (user)** — list under Verification. Findings become step 9b fixes.

**Step 10 — UI tests** (finding 4: own step)
- A `records` UI-testing scenario: the `history` sessions, plus a saved Bench Press session at **now − 45 days, 18:00** (always outside 1M, inside 3M; finding 1; a contract helper gives the date), plus a finished "Long Rests" session waiting for Save with a heavier Bench Press set (e.g. 10 × 70), **started after the `history` sessions** (anchor + 40 min, which may be after `now`, as `history` already allows; finding 3). Contract texts in `UITestingContract`. Scenario unit tests: every session's day and order, including a seed at 00:00:05 and at 00:20 (the summary session still starts last).
- `ProgressUITests`: summary shows "New Records" with the expected rows → Save → History → today → detail shows the PR badge → "Show Bench Press progress" → Records show 70 kg with today's date; Progress tab → search "Bench" → Bench Press → 1M and 3M give different "N workouts" lines (finding 6: the line, not counting chart marks). A short probe first checks that chart points are readable to XCUITest. Tests depending on "today" use `skipNearMidnight`.
- Run only `ProgressUITests` locally (`-test-iterations 3 -run-tests-until-failure`), the scenario's unit tests and `build-for-testing`.

**Step 11 — Wrap-up**
- `FEATURES.md` F7/F8: the decisions the spec didn't state (first time is the baseline, strictly greater, 0 never counts, rounding to 0.1 kg, badges "when set", records derived, ranges from the start of the day, archived exercises marked), and §4 (no record model).
- This plan's status, the phase 6 memory note; push and the PR to `main` (with the user, after #7 is merged); CI green.

## Hooks left for later phases
- **Phase 7 (export):** records are derived, so the export has nothing extra to write.
- **UI tidying session:** chart styling and a y axis that doesn't start at 0, the PR capsule's look, bodyweight exercises' flat charts.

## Verification
- Each step: the build, the step's unit suites on iPhone 17 / iOS 27.0, the Release build where noted, and the `code-reviewer` review (runtime checks in steps 4 and 8). Full unit and UI suites on GitHub CI with the phase PR.
- **Manual check part A (user, iPhone 17 / iOS 27 simulator, `history` scenario):** finish a workout with a heavier bench set → the summary lists the new records; Back to Workout, lower the weight in review → the record rows update; Save → the detail shows the same records as badges, with VoiceOver text; a workout matching the old best shows no records; a first-ever exercise shows none; delete the record session → the earlier session's badges are unchanged and nothing dangles.
  - Leave a session detail open in History. Rename its workout in Workouts and an exercise in Settings → Exercises. Return to History without reopening the session. Check that both names update and the badges stay the same. Add a follow-up only if the issue reproduces.
- **Manual check part B (user):** Progress tab lists only exercises with completed sets, grouped, searchable; an archived exercise still listed with "Archived"; the progress screen's charts at 3M by default, 1M / 6M / 1Y / All change the axis and the "N workouts" line; Records show values and dates; Show Progress from the detail; Czech region shows "62,5 kg"; accessibility text size; VoiceOver on a chart reads each session once with its date and value.

## Review decisions

**Architect review of the plan (2026-11-14), verdict "Approve with changes", 11 findings, all accepted by the user as recommended:**
1. [Major] 1M check and UI test depended on the day of the month → **accepted**: a session at now − 45 days in the `records` scenario; ranges start at the start of the day.
2. [Major] Data source and recomputation of the progress views unstated; two ways to build performances → **accepted**: one builder from a `SessionSnapshot`; views derive into `@State` in `.task(id:)` keyed on finished session IDs; the detail reads only its own exercises.
3. [Minor] Summary and detail compared against different sessions → **accepted**: one "earlier" rule with an ID tie-break; the `records` summary session starts after the history ones; the baseline loads once in `ActiveSessionView`'s `.task`.
4. [Minor] Steps 7–9 too big and out of order → **accepted**: 7 screen, 8 tab + link, 9 user check, 10 UI tests, 11 wrap-up.
5. [Minor] Rounding must match the formatter; record date ties → **accepted**: `rounded(_:)` half-to-even everywhere; the date is the first session reaching the best.
6. [Minor] Chart accessibility and UI-test visibility → **accepted**: line mark hidden from accessibility, chart titles as headers, an "N workouts" line the UI test checks.
7. [Minor] Chart x axis should show the range → **accepted**: `.chartXScale(domain:)`; the y axis left for the tidying session.
8. [Minor] Step 4 breaks `HistoryPreviewDataTests` → **accepted**: updated and run in step 4.
9. [Minor] Identical "Show Progress" rows; ambiguous condition → **accepted**: label names the exercise, identifier; shown when the exercise is on the Progress tab.
10. [Minor] "1RM" spoken badly → **accepted**: "one-rep max" in spoken forms.
11. [Question] Same-name exercises in the Progress list → **accepted**: archived ones get an "Archived" line.

**Step 1 code review, verdict "Approve with fixes", 3 minor findings, all accepted by the user.** 31 tests passed. Implementer's additions, **accepted**: `RecordBest` / `RecordBadges` value types and the public helpers `value(of:for:)`, `value(of:in:)`, `setID(holding:in:)`, `isEarlier(_:than:)`; the builder merges an exercise listed twice in one session into one performance (templates can't hold an exercise twice).
1. [Minor] `rounded`'s comment claimed it matches the formatter on raw doubles; it doesn't (156 of 60,000 grid cases differ) → **fixed**: comment says to format only rounded values, with a test; Decisions note added for later steps.
2. [Minor] The 52.5 × 1 case and an on-grid tie weren't tested → **fixed**: both pinned (52.5 × 1 = 54.3).
3. [Minor] Merging a repeated exercise untested → **fixed**: test added.

**Step 2 code review, verdict "Approve", 1 optional minor finding, accepted by the user.** 15 tests passed (`RecordsLibraryTests`, `HistoryLibraryTests`); building snapshots through `SessionLibrary` has no side effects.
1. [Minor] The `exerciseIDs` filter ran after every session's snapshot was built → **fixed**: sessions without a requested exercise are skipped before their snapshot, and an empty set returns `[]` at once.

**Step 3 code review, verdict "Approve", no findings.** 22 tests passed (`RecordMessagesTests`, `SessionSummaryContentTests`); Debug and Release builds clean. Runtime check on iPhone 17e / iOS 27 with the `history` scenario: a 10 × 70 Bench Press set lists four rows (70 kg, est. 1RM 93.3, set volume 700, session volume 1,200 kg), a tie lists none, a relaunch after a kill on the summary shows the same rows, and a second workout in the same run compares against the one just saved (each workout gets a fresh `ActiveSessionView`). Implementer's choices, **accepted**: `SessionSummaryContent` takes the snapshot, session ID, history and names as defaulted init parameters; the rows are built in `RecordMessages.rows(for:among:names:locale:)`.

**Step 4 code review, verdict "Approve", no outstanding findings.** 21 tests passed (`SessionDetailContentTests`, `HistoryPreviewDataTests`). Debug and Release builds passed, with Xcode module cache warnings in Release. The iPhone 17e history scenario showed a PR on 10 × 70 kg, a 1,200 kg Bench Press session volume record, no badge for a tie, and the original 1,100 kg record after deletion. The view reuses loaded content when names are unchanged. Cross-tab renaming remains a step 5 manual check.

**Step 4 badge refinement.** The trophy and semibold PR caption share the primary foreground on the existing quaternary capsule. The trophy scales from 11 pt with Dynamic Type. The gap is 4 pt, with 8 pt horizontal and 4 pt vertical padding.

**Step 5b code review, verdict "Approve", no findings.** All 44 targeted tests and Release passed on the independent rerun. The iPhone 17e check confirmed that the saved 70 kg workout lists all four records after the last exercise as requested in the layout revision, the PR badge and volume line remain, and the tied workout has no records section.

**Step 6 code review, verdict "Approve", no findings.** The Debug build and both runs of the 11 targeted tests passed on iPhone 17 with iOS 27. For step 7, pass one exercise’s performances to `ExerciseProgressContent`. Each point carries all three rounded metrics. The range filters the points and determines the chart domain and workout count. The four record rows always cover the full history.

**Step 7 initial code review, verdict "Approve with fixes".** Debug and Release passed. The preview test passed twice. A temporary iPhone 17e navigation harness showed the screen in light and dark modes, all ranges, one workout, bodyweight and an empty period. The reviewer flagged missing 0 kg labels for all-zero charts and suggested matching the empty card spacing to the chart group. Both fixes accepted by the user.

**Step 7 layout revision.** Each metric has its own card. The empty-period message uses the same spacing and rounded corners. All-zero charts show an explicit 0 kg axis label. The iPhone 17e screenshot run covered light and dark modes, the records list, bodyweight and an empty period.

**Step 7 follow-up review, verdict "Approve".** Both findings resolved. Independent Release build and preview test passed on iPhone 17 with iOS 27 without warnings.

**Step 8 code review, verdict "Approve", no code findings.** The Release build and all 23 targeted tests passed independently. Temporary iPhone 17e checks verified both routes, grouping, search including no results, archived exercises, empty history and the chart changing from three workouts to two after deletion. The search check passed after correcting the temporary typing helper. The history fixture has less than three months of data, so All spans a shorter period than 3M.

**Step 10 initial code review, verdict "Approve with fixes".** The user accepted one minor finding. The scenario test now matches 55 kg to the workout 45 days ago and 65 kg to the previous month’s 15th, even if those dates coincide. The range test accounts for future starts at 00:30 and 00:40 and for the 15th falling inside or outside 1M.

**Step 10 verification (2026-12-31).** Swift simulator type checks passed for the UI tests with their support files and for both unit suites with the updated fixture and the previously built app module. A separate Foundation check passed 21,915 calendar cases across Prague, Los Angeles and UTC. Evidence in `/tmp/WB6-10.zIO5Uq/`. The sandbox blocked CoreSimulator and the generic simulator build failed on the widget preview macro. No simulator tests ran. Still required on iPhone 17 / iOS 27.0: build-for-testing, UITestingLaunchTests, UITestingScenarioTests and ProgressUITests with three iterations stopping at the first failure. Check the chart point probe in the UI activity log and count tests from the result bundles.

**Step 10 follow-up review, verdict "Approve".** The date and weight checks resolve the finding. Simulator verification remains open.

**Step 10 simulator verification (2026-12-31).** Build-for-testing passed on iPhone 17 with iOS 27.0 using Xcode 27.3. The `UITestingLaunchTests` and `UITestingScenarioTests` result bundle reports 28 passed tests, with 30 executions including the parameterized cases and zero skips. Evidence is in `/tmp/WB6-close.VNuD24/Build.xcresult` and `/tmp/WB6-close.VNuD24/Unit.xcresult`.

**Step 10 UI selector correction.** The first UI run hit XCUITest’s 128-character identifier limit on the record badge’s spoken label. The corrected test uses its existing exact-label predicate to assert the complete label. The independent re-review approved this fix with no additional findings.

**Step 10 range test and chart probe.** `testSearchAndChangeBenchPressRange` passed all three serial iterations in `/tmp/WB6-close.VNuD24/ProgressUI.xcresult`. The activities report `Older max weight point readable by XCUITest: false` in each iteration. The UI test’s range assertions use the visible workout count.

**Step 10 badge test rerun.** The incremental build-for-testing passed. `testNewRecordsSurviveSaveAndOpenFromHistory` passed all three serial iterations with the corrected selector, with zero skips. The rerun covered this test only to reduce simulator load. Evidence is in `/tmp/WB6-close.VNuD24/BuildAfterSelectorFix.xcresult` and `/tmp/WB6-close.VNuD24/BadgeUI.xcresult`.

## Phase 6 closure handoff (2026-12-31)

- [x] Implementation and independent reviews (steps 1–8 and 10; including 5b).
- [x] User manual verification (steps 5 and 9).
- [x] Step 11: update `FEATURES.md` F7/F8 and §4 with the approved Phase 6 behavior; capture the phase handoff here.
- [x] Step 10: iPhone 17 / iOS 27.0 build-for-testing, `UITestingLaunchTests` and `UITestingScenarioTests`, three passing serial iterations of each `ProgressUITests` test, and inspection of the older max-weight chart accessibility probe.
- Full unit and UI verification, Debug and Release builds, and closure status are tracked in [Phase 6 pull request CI](https://github.com/APoukar/WorkoutBuddy/actions?query=branch%3Aphase-6-progress+event%3Apull_request). The PR targets `main`, which includes the merge of PR #7 (`25aa09e`).

**Resume note:** F7/F8 are implemented in `WorkoutBuddy/Features/Progress/`, with shared `ExercisePerformance` / `RecordRules` / `RecordsLibrary` derivation and tests. No SwiftData migration or stored PR data. History and Progress show archived exercises and the historical badges recalculate on deletion. Phase 7 (F9) exports JSON through the share sheet; records need no additional persisted data in the export. Chart and badge visual polish remains separate. Phase 8 raises the deployment target to iOS 27.
