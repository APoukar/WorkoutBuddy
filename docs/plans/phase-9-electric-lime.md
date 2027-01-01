# Phase 9 — Electric Lime

**Resume here.** The user chose Electric Lime revision 2. Step 1 committed as bdb174f. Step 2 committed as 8ea109d. Step 3 committed as 685229d. Step 4 committed as 88b1537. Step 5 complete. The independent reviewer approved with no findings and the user accepted the result and approved the commit. Branch `phase-9-electric-lime` starts at `origin/main` e4cf4f2 (phase 6 PR #8). Phase 9 is a working number to avoid colliding with export (7) and the iOS 27 target change (8). Neither is a prerequisite. Check the actual deployment target before using newer APIs.

**Status** — All five planned implementation steps are complete. Manual VoiceOver verification remains outstanding. The existing AGENTS.md edit predates this branch and is unrelated. Architecture review waived by the user for the handoff. The user requested implementation on 2026-12-31.

## Step 1 evidence — 2026-12-31

- Scoped the palette and type to Workouts. The native toolbar clipped the title, so a safe-area header holds the title and 44 pt add action. Native list links and swipe actions remain. Decorative numbers disappear at accessibility sizes. System tab selection styling remains unchanged.
- iPhone 17 / iOS 27.0 build passed. After the header adjustment the test build passed and TemplateEditorUITests passed 3/3 in `/tmp/LimeStep1.xcresult`. Includes spoken subtitle, scrolling and opening a long name. Title/card contrast 12.8:1, subtitle/card 6.6:1.
- Simulator captures in `/tmp/lime-final-templates.png`, `/tmp/lime-final-empty.png`, `/tmp/lime-final-workoutList.png` (AX5), `/tmp/lime-light.png` (AX5, light system appearance). Full heading and separated cards visible. Manual VoiceOver, edit/back and swipe-delete checks were left to the user.
- The user approved both review fixes. Use the iOS-provided Avenir Next Condensed Heavy Italic for the heading, scaled relative to large title. The scrolling test now checks the long-name row is initially unreachable and becomes hittable before tapping.
- The targeted test build passed on iPhone 17 / iOS 27.0, with 1/1 passing in `/tmp/LimeRecheck.xcresult`. Updated standard and AX5 captures `/tmp/lime-fixed-templates.png` and `/tmp/lime-fixed-workoutList.png` show the full italic heading. The original reviewer rechecked and approved both fixes with no remaining findings.

## Step 2 evidence — 2026-12-31

- The active set uses a scoped dark palette, the existing elapsed timer, a segmented bar through the current ordered exercise, larger editable numbers, a Next set card and pinned actions. Previous is absent until review is available. The card keeps the original spoken preview and final-set wording. The existing single-line workout name truncates visually at large sizes. Manual VoiceOver and device acceptance remain with the user.
- iPhone 17 / iOS 27.0 test builds passed. `/tmp/Lime2Unit.xcresult` passed 80/80 (SessionSnapshotTests, SessionMessagesTests and doneWithoutRestOpensTheNextSet). Includes first/last positions, repeated exercise IDs and 120 exercises.
- SessionFlowUITests and ReviewSetsUITests passed all 10 distinct tests across two runs. `/tmp/Lime2UI.xcresult` passed 10/11 including a temporary capture test. The new spoken-preview assertion assumed a static text element. After querying the exact accessibility label across element types, `/tmp/Lime2Flow.xcresult` passed 1/1 on the affected flow.
- Final screenshots in `/tmp/Lime2Final/` — `first.png`, `middle.png`, `last.png`, `bodyweight.png`, `large.png`, `largeScrolled.png`. Initial capture runner terminated on launch and succeeded on retry. Final captures show increased spacing and a solid background behind the pinned controls at AX5. The temporary capture harness was removed.
- The user approved the hit-area fix. Pause and all four step buttons now define circular hit areas inside their framed labels. The new near-edge tap test passed 1/1 on iPhone 17, iOS 27.0 in `/tmp/Lime2Edge.xcresult`. The original reviewer rechecked and approved with no remaining findings.

## Step 3 evidence — 2026-12-31

- Rest keeps the preceding ordered exercise lit until the next set appears. Undo at the exercise boundary returns to the edited set. The shared card preserves the rest accessibility label and value. The pinned pause actions retain End Workout confirmation. Countdown and elapsed-time logic are unchanged.
- The user removed the redundant visible exercise count on the active set. The bar carries exercise progress, the subtitle shows the set position, VoiceOver announces both, and review retains both in text.
- Test builds on iPhone 17 / iOS 27.0 passed. `/tmp/Lime3Unit.xcresult` passed 168/168 (snapshot, timers, library, end and messages). `/tmp/Lime3UI.xcresult` passed 12/12 (SessionFlowUITests, both rest relaunch checks and three SessionEndUITests). Includes boundary Undo with 57.5 kg, paused rest, automatic advance, resume, cancellation and early end.
- `/tmp/Lime3Screens.xcresult` passed 1/1 temporary capture test. `/tmp/Lime3Shots/` contains `active.png`, `rest.png`, `paused.png`, `largeRest.png`, `largeCard.png` and `largePaused.png`. At AX5 the long workout title truncates as before and the bodyweight preview scrolls above the pinned buttons. Temporary capture code and fixture changes were removed before the final UI run. Manual VoiceOver and device acceptance remain with the user.

- 2027-01-01 — The user approved the contrast fix. Paused elapsed-time caption contrast improved from about 3.1:1 to 5.0:1 at standard size and 4.9:1 at AX5. Compare `paused.png` and `largePaused.png` in `/tmp/Lime3Shots/` and `/tmp/Lime3After/`. The temporary capture and resume check passed 1/1 in `/tmp/Lime3Contrast.xcresult`. The original reviewer rechecked and approved with no remaining findings.

## Step 4 evidence — 2027-01-01

- Exercise progress keeps all three charts and five ranges. Each chart shows the latest in-range value and date. The four trophy rows show all-time bests with dates or “No record yet”. The exercise title wraps and archived exercises have a visible label. Changes are scoped to this destination from Progress or History. Calculations and persistence are unchanged.
- iPhone 17 / iOS 27.0 test builds passed. `/tmp/Lime4Unit.xcresult` passed 26/26 (progress content, preview data, range rules, record messages and library). `/tmp/Lime4UI.xcresult` passed 7/7 (scenario unit test, all three ProgressUITests, both current-day and previous-month History detail tests, temporary screenshot test).
- After adjusting margins around the count and chart endpoints and limiting the long title to AX1, `/tmp/Lime4Recheck.xcresult` passed 4/4 (ProgressUITests and temporary capture). XCUITest read the older max-weight point by date and spoken 55 kilograms. Manual VoiceOver remains with the user.
- Screenshots in `/tmp/Lime4Final/` — `charts.png`, `estimated.png`, `records.png`, `archived.png`, `bodyweight.png` and `largeRecords.png`. The archived bodyweight scenario checks an empty 3M period, one workout in All and no positive records.
- The single-point AX5 capture passed 1/1 in `/tmp/Lime4Point.xcresult`. `/tmp/Lime4Points/point1.png` shows the full zero-weight point. Temporary capture code removed. Independent review approved with no findings.

## Step 5 evidence — 2027-01-01

- The summary shows a trophy for completed workouts, with a quieter Workout Ended heading for early endings or no completed sets. The panel always shows duration, sets done, skipped (including zero) and volume. Unperformed sets appear separately. Stats stack at accessibility sizes. Record highlights use the existing calculations. Review Sets, swipe, Back to Workout and confirmed discard remain available as before.
- The primary button now reads Save Workout. UI tests share the new lookup. Discard replaces Save when nothing was completed, with the original explanation.
- iPhone 17 / iOS 27.0 test builds passed. `/tmp/Lime5Stats.xcresult` passed 124/124 (summary content, stats, messages, records and session end). The first test build exposed ambiguous array comparisons in new assertions, replaced with separate count checks.
- `/tmp/Lime5End.xcresult` passed 4/5 including temporary capture. The volume query found the standalone caption before its value. Grouped duration and volume into one accessibility element each and removed the capture harness. `/tmp/Lime5UI.xcresult` passed 15/15 including all SessionEndUITests and ReviewSetsUITests and affected Progress, History, Recovery and SessionFlow tests.
- Screenshots in `/tmp/Lime5Shots/` — `complete.png`, `early.png`, `discard.png`, `records.png`, `recordsScrolled.png`, `large.png`, `largeStats.png`, `bodyweight.png`. Captured before the accessibility grouping fix. Manual VoiceOver and device acceptance remain with the user.

## Visual target

![Set, rest and paused](electric-lime/session.png)

![Workout selection, exercise progress and summary](electric-lime/overview.png)

These are generated visual references with sample data. Preserve existing behavior and content wherever a mock omits something. In particular keep the elapsed workout timer beside the workout name on set and rest screens. The status bar clock does not replace it. Read FEATURES.md F2–F8 and §§4–6 alongside the current views.

| Role | Starting hex |
| --- | --- |
| Graphite background | #1D1F24 |
| Cards | #303239 |
| Secondary controls | #42444A |
| Electric lime | #CEFF29 |
| Primary text | #FFFFFF |
| Secondary text | #B8BAC4 |
| Destructive accent | #FF796E |

Use dark glyphs on lime. Keep generous gaps between groups, consistent horizontal insets and room above the home indicator. Reserve bold italic athletic headings for the overview screens. Use readable mixed case for session titles and labels, stable-width digits for timers and large clear numbers. Start with system fonts. Avoid the first mock's oversized buttons, side-by-side value tiles and dense all-caps text.

## Proposed implementation steps

1. **Establish the visual style on Workouts.** Add a small shared SwiftUI palette and type styles, scoped to the pictured surfaces. Apply them to `WorkoutListView`. Use spaced rounded cards, subtle decorative ordinals hidden from VoiceOver, existing subtitles, chevrons and a compact lime add button. Keep navigation, editing, deletion, empty state and existing tab destinations. Check short and long names, scrolling, empty and populated lists, and run relevant TemplateEditorUITests.
2. **Update the active set.** Keep `SessionHeaderView` with elapsed time and pause. Add a thin segmented bar below it. Each segment represents one ordered **exercise**. Highlight through the current exercise as pictured. As revised by the user during step 3, show only “Set 2 of 4” on the active set and keep the full exercise and set positions for VoiceOver. Derive position from SessionSnapshot exerciseCount and entry exerciseIndex, never from unique names or IDs. Keep `SetEditorContent`, `LargeRepsControl`, `LargeWeightControl` and their existing stacked minus / editable value / plus rows, step sizes, keyboard and accessibility layouts. In `SetScreenView` use the existing preview text in a reusable Next set card, preserving final-set wording and spoken text. Move Previous into the pinned action row alongside Done and Skip set. Keep previous availability, review swipe, identifiers and callbacks. Test first/last positions, repeated exercises, long workouts, zero rest and review navigation with targeted unit tests, SessionFlowUITests and ReviewSetsUITests.
3. **Match rest and pause.** Retain `RestScreenView` title, smooth countdown ring, remaining caption and timestamp logic. Show the same bar and Next set card in the same locations. Boundary rule for rest after the final set of an exercise — keep the just-finished exercise highlighted until the next set appears. Derive it from ordered entries preceding the rest's next index. Keep Undo availability and Skip rest behavior. Preserve `PausedOverlayView` material, centered pause symbol, frozen elapsed time, modal accessibility and End workout confirmation. Use compact icon buttons throughout with short captions, roughly 56 pt circles and at least 44 pt hit areas. Use check, previous chevron, double forward chevron, undo arrow, play and coral stop square as pictured. Keep full accessible names. Check transitions, undo across an exercise boundary, paused rest, relaunch and early end with targeted unit tests and relevant SessionFlowUITests, RecoveryUITests and SessionEndUITests.
4. **Style exercise progress.** In `ExerciseProgressView` use lime chart strokes, restrained fill, quiet grid lines and record rows with trophy icons. Use actual metrics, units, dates and existing definitions. Preserve all charts, time ranges, chart accessibility, empty states and history links. The illustration condenses the screen. Check ProgressUITests and relevant HistoryUITests, including archived exercises.
5. **Celebrate completion.** In `SessionSummaryView` use the existing title and workout name, a trophy motif, a two-by-two stats panel, subdued tinted record highlights and a prominent Save Workout action. Adapt for early endings, multiple or no records and larger text. Keep Review Sets, Back to Workout, Discard, confirmation and disabled-save explanations. Preserve record rules including first-session baselines. Check SessionEndUITests, ReviewSetsUITests and relevant ProgressUITests.

## Verification and boundaries

For each step build and run affected checks once on iPhone 17 / iOS 27.0 using AGENTS.md. Count results from xcresult. Capture matching simulator screenshots during the same pass, compare spacing with these boards and record evidence paths here. Check large Dynamic Type, long names, bodyweight, contrast and VoiceOver labels. Keep pinned controls reachable. Leave manual acceptance to the user. Full regression runs stay in CI.

The six pictured screens define this pass. No changes to persistence, session timing, PR calculations, widget, notifications or other app flows. No global forced appearance, new font dependency or animations decided. Partial filling of the current segment by sets was an optional suggestion. Default to the simple exercise bar shown here unless the user chooses otherwise. Confirm broader light-mode treatment before applying a global theme.
