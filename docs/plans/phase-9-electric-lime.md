# Phase 9 — Electric Lime

**Resume here.** The user chose Electric Lime revision 2. Step 1 complete. The user accepted the result and approved the commit including the plan and reference images. Branch `phase-9-electric-lime` starts at `origin/main` e4cf4f2 (phase 6 PR #8). Phase 9 is a working number to avoid colliding with export (7) and the iOS 27 target change (8). Neither is a prerequisite. Check the actual deployment target before using newer APIs.

**Next action** — resume with step 2 (active set). The existing AGENTS.md edit predates this branch and is unrelated. Architecture review waived by the user for the handoff. The user requested implementation on 2026-12-31.

## Step 1 evidence — 2026-12-31

- Scoped the palette and type to Workouts. The native toolbar clipped the title, so a safe-area header holds the title and 44 pt add action. Native list links and swipe actions remain. Decorative numbers disappear at accessibility sizes. System tab selection styling remains unchanged.
- iPhone 17 / iOS 27.0 build passed. After the header adjustment the test build passed and TemplateEditorUITests passed 3/3 in `/tmp/LimeStep1.xcresult`. Includes spoken subtitle, scrolling and opening a long name. Title/card contrast 12.8:1, subtitle/card 6.6:1.
- Simulator captures in `/tmp/lime-final-templates.png`, `/tmp/lime-final-empty.png`, `/tmp/lime-final-workoutList.png` (AX5), `/tmp/lime-light.png` (AX5, light system appearance). Full heading and separated cards visible. Manual VoiceOver, edit/back and swipe-delete checks were left to the user.
- The user approved both review fixes. Use the iOS-provided Avenir Next Condensed Heavy Italic for the heading, scaled relative to large title. The scrolling test now checks the long-name row is initially unreachable and becomes hittable before tapping.
- The targeted test build passed on iPhone 17 / iOS 27.0, with 1/1 passing in `/tmp/LimeRecheck.xcresult`. Updated standard and AX5 captures `/tmp/lime-fixed-templates.png` and `/tmp/lime-fixed-workoutList.png` show the full italic heading. The original reviewer rechecked and approved both fixes with no remaining findings.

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
2. **Update the active set.** Keep `SessionHeaderView` with elapsed time and pause. Add a thin segmented bar below it. Each segment represents one ordered **exercise**. Highlight through the current exercise as pictured. Keep “Exercise 2 of 5 · Set 2 of 4” in text. Derive position from SessionSnapshot exerciseCount and entry exerciseIndex, never from unique names or IDs. Keep `SetEditorContent`, `LargeRepsControl`, `LargeWeightControl` and their existing stacked minus / editable value / plus rows, step sizes, keyboard and accessibility layouts. In `SetScreenView` use the existing preview text in a reusable Next set card, preserving final-set wording and spoken text. Move Previous into the pinned action row alongside Done and Skip set. Keep previous availability, review swipe, identifiers and callbacks. Test first/last positions, repeated exercises, long workouts, zero rest and review navigation with targeted unit tests, SessionFlowUITests and ReviewSetsUITests.
3. **Match rest and pause.** Retain `RestScreenView` title, smooth countdown ring, remaining caption and timestamp logic. Show the same bar and Next set card in the same locations. Proposed boundary rule for rest after the final set of an exercise — keep the just-finished exercise highlighted until the next set appears. Derive it from ordered entries preceding the rest's next index. Keep Undo availability and Skip rest behavior. Preserve `PausedOverlayView` material, centered pause symbol, frozen elapsed time, modal accessibility and End workout confirmation. Use compact icon buttons throughout with short captions, roughly 56 pt circles and at least 44 pt hit areas. Use check, previous chevron, double forward chevron, undo arrow, play and coral stop square as pictured. Keep full accessible names. Check transitions, undo across an exercise boundary, paused rest, relaunch and early end with targeted unit tests and relevant SessionFlowUITests, RecoveryUITests and SessionEndUITests.
4. **Style exercise progress.** In `ExerciseProgressView` use lime chart strokes, restrained fill, quiet grid lines and record rows with trophy icons. Use actual metrics, units, dates and existing definitions. Preserve all charts, time ranges, chart accessibility, empty states and history links. The illustration condenses the screen. Check ProgressUITests and relevant HistoryUITests, including archived exercises.
5. **Celebrate completion.** In `SessionSummaryView` use the existing title and workout name, a trophy motif, a two-by-two stats panel, subdued tinted record highlights and a prominent Save Workout action. Adapt for early endings, multiple or no records and larger text. Keep Review Sets, Back to Workout, Discard, confirmation and disabled-save explanations. Preserve record rules including first-session baselines. Check SessionEndUITests, ReviewSetsUITests and relevant ProgressUITests.

## Verification and boundaries

For each step build and run affected checks once on iPhone 17 / iOS 27.0 using AGENTS.md. Count results from xcresult. Capture matching simulator screenshots during the same pass, compare spacing with these boards and record evidence paths here. Check large Dynamic Type, long names, bodyweight, contrast and VoiceOver labels. Keep pinned controls reachable. Leave manual acceptance to the user. Full regression runs stay in CI.

The six pictured screens define this pass. No changes to persistence, session timing, PR calculations, widget, notifications or other app flows. No global forced appearance, new font dependency or animations decided. Partial filling of the current segment by sets was an optional suggestion. Default to the simple exercise bar shown here unless the user chooses otherwise. Confirm broader light-mode treatment before applying a global theme.
