# Phase 10 — Electric Lime throughout the app

**Resume here.** Steps 1–6 are complete. See the evidence below and Git history for their implementation commits. The user waived architecture review for this plan. Independent code review applies to each implementation step.

**Next session** — check Git status, recent commits, this handoff and the relevant [FEATURES.md](../../FEATURES.md) sections. Continue with step 7, Set review and final consistency check. Wait for explicit approval before each commit. Never push without authorization.

## Design decisions

The user liked the shipped Phase 9 views. Extend their styling to the remaining in-app screens and presented sheets. Preserve those existing designs. **The following decisions supersede generated details in the boards.**

- **History** keeps Recent workouts below the calendar. The calendar-only alternative was declined. Keep the existing day and session navigation.
- **Progress landing** keeps searchable muscle groups, last-done dates and archived labels. Remove the repeated green arrows. Use a single disclosure chevron. No miniature charts.
- **Settings** follows the first board with grouped controls, sound and haptic switches. Keep help text and permission handling.
- **Workout and exercise editors** use icon buttons for Edit (lime pencil), Cancel (grey circle with xmark) and Save (lime circle with black checkmark). Keep disabled, validation, discard and confirmation states. Apply to creation and editing.
- **Start Workout and Delete Exercise** were suggested for icon treatment. Proposed defaults are a centered lime play circle with a short Start Workout caption and a separated coral trash button for Delete Exercise. Keep the existing deletion safeguards. These two treatments are flexible. Preserve clear labels on repeated Delete Set actions.
- **Workout action follow-up** keeps one native toolbar background behind the workout detail pencil and the workout editor Cancel and Save glyphs. Start Workout uses a larger lime play circle. Delete Workout uses a matching coral trash circle pinned to the bottom of the editor, with the same gray caption as Start Workout and keeps the deletion confirmation.
- **Set review** gets a light styling pass only. Match the active editor, omit the extra oversized review title and avoid further design exploration.
- Use the existing [ElectricLime](../../WorkoutBuddy/Shared/ElectricLime.swift) tokens and Avenir Next Condensed Heavy Italic for page titles. Use bold mixed-case section headings, slate groups, graphite backgrounds, secondary silver text, lime actions and coral destructive controls. Keep the spacing of the shipped screens. Colours, labels, dates, tab icons and sample values in generated images are illustrative. Existing app behavior and copy take priority.

## Visual references

### Main tabs — use this History layout, omit the Progress arrows
![History with recent workouts, Progress and Settings](phase-10-mockups/tabs.png)

### History drill-down — use the middle and right screens
![Calendar alternative, multi-session day and session detail](phase-10-mockups/history.png)

### Workout detail, workout editor and exercise sets — apply icon decisions above
![Workout template flow](phase-10-mockups/workouts.png)

### Exercise library, exercise editor and picker
![Exercise management](phase-10-mockups/exercises.png)

### Review, empty Progress and denied notification permission
![Secondary states](phase-10-mockups/states.png)

## Implementation sequence

1. [x] **Shared styling and Progress landing (F7–F8).** Start with ProgressTabView as a working example. Reuse the WorkoutListView header approach where native titles clip. Add only shared styles needed for cards, section headings, search, empty states and toolbar actions. Audit RootTabView, selected tab tint, navigation bars and sheet backgrounds in both system appearances. Retain native navigation, search, tab icons and keyboard behavior. Avoid changing unrelated system surfaces. Verify grouped rows, long names, archived entries, empty/no-match states and navigation to the shipped chart. Run relevant ProgressUITests.

2. [x] **History calendar and Recent workouts (F6).** Style HistoryView and its existing UICalendarView wrapper. Keep local dates, dots, today, month bounds, swipe, Today jump, empty state and day selection. Reuse HistoryLibrary.finishedDescriptor() results. Proposed limit is the latest three saved sessions by descending start time, independent of the displayed month. Include completed and ended-early sessions, exclude unsaved/in-progress sessions, hide the section when empty. Use referenced workout names, local start date and duration. Open detail directly by session ID even on multi-session days. Refresh after save or deletion. Document the addition in FEATURES.md F6. Test ordering, limit, eligibility and updates, plus HistoryUITests for direct detail, back, deletion and calendar routing.

3. [x] **History day and session detail (F6–F8).** Style HistoryDayView and SessionDetailView. Show day rows with start time and duration. Group duration and volume, then per-exercise set rows with actuals, changed plans, skipped/not performed and PR badges. Preserve ended-early state, Show Progress links, existing Records Achieved section after exercises and confirmed deletion. Keep archived/deleted references readable. Verify multiple sessions, no records, several records and recalculation after deletion with relevant HistoryUITests and ProgressUITests.

4. [x] **Settings and compact controls (F9).** Style SettingsView, Exercises link, first-set defaults, Weight Step, rest-end alerts and denied-permission Open Settings row. Reuse RepsStepper, WeightField and RestStepper across forms. Keep direct entry, units, increments, bounds, persistence and helper copy. Check toggles, keyboard dismissal, relaunch and notification permission states with targeted settings tests and simulator UI coverage. Add focused coverage where missing.

5. [x] **Exercise library, editing and picker (F1–F2).** Apply shared list styles to ExerciseListView and ExercisePickerView. Distinguish navigation chevrons from add controls. Keep muscle filter, search, Added state and existing selection rules. Style ExerciseEditorView for new/edit, custom defaults, validation, keyboard, archive/delete safeguards and icon actions. Test duplicate names, optional overrides, filtering and archive behavior with affected unit tests and relevant TemplateEditorUITests. Add UI checks for uncovered library actions.

6. [x] **Workout detail and template editing (F2–F3).** Style WorkoutDetailView, WorkoutEditorView and ExerciseSetsView. Align set numbers, summaries and rest times. Keep the pinned start control, blocked-start explanations, exercise reordering, add/remove, set editing, last-set protection, save/cancel and destructive confirmations. Verify long names, bodyweight, invalid input, discard, reorder, saved edits and launching a session with TemplateEditorUITests and affected SessionFlowUITests.

7. [ ] **Set review and final consistency check (F3, F5).** Reuse the existing SetEditorContent and session controls in SetReviewView. Preserve previous/next, swipe, done/skipped changes, pause, return to current set or summary and recovery. Run ReviewSetsUITests and affected SessionEndUITests. Walk all four tabs, nested screens and sheets for unstyled backgrounds, controls, empty/error states and regressions to Phase 9. Record remaining manual checks and update FEATURES.md and this handoff.

## Step 1 evidence — 2027-01-01

- Progress uses the Electric Lime title in the native navigation bar, with an always-visible native search drawer. Inset muscle-group cards show the exercise name, Archived label when applicable, last-done date and the system chevron. Both empty states use the native unavailable view on graphite.
- Workouts and Progress use graphite tab-bar styling and the native selected-tab indicator. Independent review identified that a root lime tint could recolour controls on light native sheets. Removed the root tint. The light captures also showed low-contrast tab icons over History and Settings when those tabs published dark bar preferences. History, Settings and editor sheets use their system appearance until their own steps.
- The initial light run passed four checks and found two failures in the test helper that looked up the native search close button. The query correctly reached the no-match state, and the final test checks that state directly. The initial dark capture verified the full principal title, the archived long name at accessibility XXXL and the no-match state with a keyboard.

- Debug test builds passed for iPhone 17 / iOS 27.0. All five Progress UI tests passed across `/tmp/Phase10Step1VerifiedLight.xcresult` (3/3 including capture) and `/tmp/Phase10Step1VerifiedDark.xcresult` (4/4 including capture). The tests covered empty, no-match, search-to-chart and range changes, archived bodyweight history, and saved records opened from History.
- Screenshots are in `/tmp/Phase10Step1Evidence/light/` and `/tmp/Phase10Step1Evidence/dark/`. The Progress, no-match, large-text, Workouts and editor screenshots show the final styles for those screens. The History and Settings shots in those folders were captured before restoring their native tab-bar appearance.

- The light contrast follow-up and History-to-chart rerun passed 2/2 in `/tmp/Phase10Step1TabContrast.xcresult`. Final light tab and empty-state captures are in `/tmp/Phase10Step1Evidence/tab-contrast/`. Both temporary screenshot harnesses were removed.
- Independent review found the root tint issue and verified its removal and the final preference scope in code. The reviewer verified the initial light and dark results and screenshots. The reviewer hit its usage limit before checking the final follow-up bundle, which the main session verified. Manual VoiceOver and device acceptance remain with the user.

## Step 2 evidence — 2027-01-01

- History uses the Electric Lime heading, graphite background and slate calendar card. The existing native calendar retains local dates, month bounds, navigation, today highlighting and day routing. History uses lime dots and a lime Today action. Native calendar controls keep their system tint.
- Recent workouts is a separate group below the calendar. It reads the same finished-session query, shows the latest three by descending start time, and routes directly by session ID. Dates are local and durations reuse the existing pause-adjusted session stats. F6 now documents the feature.
- iPhone 17 / iOS 27.0 Debug test build and `/tmp/Phase10Step2.xcresult` passed 31/31 (25 History unit tests and six History UI tests). Screenshots from that pass are `/tmp/Phase10Step2Evidence/current-month.png` and `/tmp/Phase10Step2Evidence/history.png` (previous month, scrolled to Recent workouts).
- Independent review found an ambiguous same-day routing assertion and a misplaced contract comment. The test now checks the exact start time before and after deletion and the comment is attached to the Delete action again. The affected UI test passed 1/1 on iPhone 17 / iOS 27.0 in dark appearance in `/tmp/Phase10Step2RecentRecheck.xcresult`. Independent review approved with no open findings. Manual VoiceOver and device acceptance remain with the user.

## Step 3 evidence — 2027-01-01

- History day rows keep oldest-first order and show the referenced workout name, local start time and duration. Session detail shows the name, start time, ended-early state when applicable, a grouped duration and volume panel, then per-exercise cards and Records Achieved. At accessibility sizes the stats and set values stack. Record formulas, references and navigation are shared with the existing screens.
- The iPhone 17 / iOS 27.0 Debug build passed. `/tmp/Phase10Step3History.xcresult` passed 60/61 (55 unit checks, five History UI checks). One UI test timed out waiting for the delete alert to close, and passed on serial recheck.
- Both permanent Progress UI checks in `/tmp/Phase10Step3Progress.xcresult` passed. The new record was readable in the saved session and the chart, then the chart showed the prior best after deletion. The temporary capture reached standard and accessibility detail but its last query exceeded XCTest's identifier length limit. Screenshots from the pass are in `/tmp/Phase10Step3Evidence/` (`day.png`, `detail.png`, `records.png`, `large-detail.png`).
- Independent review found a missing combined accessibility element in the no-records assertion. The test now checks the heading and all corresponding spoken row labels through the same query as its positive assertions.
- The serial recheck passed 3/3 in `/tmp/Phase10Step3Recheck.xcresult` (single-session deletion, strengthened records regression, and accessibility XXXL PR-row capture). The screenshot is `/tmp/Phase10Step3Evidence/large-set.png`. Both capture harnesses were removed. Independent review approved with no open findings. Manual VoiceOver and device acceptance remain with the user.

- Visual follow-up increased the History Records Achieved background from 10% to 16% lime. Trophy icons stay lime and the workout summary uses its existing 10% overlay. The iPhone 17 / iOS 27.0 capture passed 1/1 in `/tmp/Phase10HistoryRecordTint.xcresult`. Screenshot: `/tmp/Phase10HistoryRecordTint/history-records-16-percent.png`.

## Step 4 evidence — 2027-01-01

- Settings uses a graphite background, slate groups, mixed-case headings and lime switches. The native Exercise Library link, Weight Step picker, helper copy and denied notification settings action remain in place. Compact native steppers and the existing decimal field keep their bounds, step sizes, keyboard accessory and editing behaviour. The value style is shared and enabled in styled forms.
- The iPhone 17 / iOS 27.0 test build passed. `/tmp/Phase10Step4Settings.xcresult` passed 54/55 (52 units and two UI checks). The persistence UI test initially looked for an individual Weight Step label, but XCTest exposes the combined selection label. The test now uses that combined label and the native Weight increment button.
- Independent review found unnecessary word breaks in the accessibility XXXL captures where icons competed for row width. Settings hides these decorative icons at accessibility text sizes. The ordinary labels and navigation remain discoverable. Actual iOS Settings handoff and permission changes after returning, VoiceOver and device acceptance remain manual checks.
- The two affected template tests and preliminary capture passed 3/3 in `/tmp/Phase10Step4Forms.xcresult`. The updated largest-size capture passed in `/tmp/Phase10Step4Recheck.xcresult`. That run also verified decimal entry, keyboard dismissal, picker selection and the 1 kg increment, but the persistence check's center tap missed the native switch. Removing the added height wrappers restored native switch interaction. `/tmp/Phase10Step4NativeRows.xcresult` passed 2/2 (switch capture and permanent relaunch test). Across the runs, all five permanent UI checks passed. Final native row screenshots are `/tmp/Phase10Step4Evidence/settings-final.png` and `/tmp/Phase10Step4Evidence/switch-on.png`; corrected largest-text label captures are in the same folder. Temporary screenshot tests were removed. Independent review approved with no open findings.
- The user approved lime plus and minus buttons as a step 4 follow-up. Styled forms use shared lime controls with 44 pt hit targets, disabled states and press-and-hold stepping. Reps and Rest retain their adjustable accessibility element. Both Weight buttons expose the current spoken kilograms, and the decimal field keeps its own input and Done accessory. Existing unstyled forms still use native steppers. The initial focused run passed 3/3 in `/tmp/Phase10Step4LimeSteppers.xcresult` (persistence, fresh-launch isolation and capture including the Weight minimum). The final run passed 2/2 in `/tmp/Phase10Step4LimeSteppersFinal.xcresult` and verified the spoken value, trailing alignment at accessibility XXXL, zero-weight disabled state and persistence. Final screenshots are in `/tmp/Phase10LimeStepperFinalEvidence/`. The temporary capture harness was removed. Independent re-review approved with no open findings.

## Step 5 evidence — 2027-01-01

- The exercise library and picker use graphite backgrounds, grouped slate rows and native search. Library rows show disclosure chevrons, and picker rows show lime plus icons or a disabled Added label. The picker retains its native muscle-group menu. The editor uses slate form sections, lime override controls, labeled Cancel and Save icons and a separate coral trash icon. The library swipe action retains its native red tint.
- The iPhone 17 / iOS 27.0 Debug test build passed. `/tmp/WorkoutBuddyPhase10Step5.xcresult` passed 54/55, including 51 units and three UI tests. The template smoke test lost keyboard focus in the workout name field before reaching the picker.
- `/tmp/WorkoutBuddyPhase10Step5Recheck.xcresult` verified the saved custom reps override and archive confirmation. The template smoke reached the picker, searched and added Bench Press, then failed to find the native search close button in XCTest. The test helper now handles the inline drawer's visible close control. Review also caught default blue library row text and tight editor title spacing. The library now explicitly uses the primary text color, and the exercise editor uses a compact title.
- `/tmp/WorkoutBuddyPhase10Step5Final.xcresult` passed 2/2 (library create, edit, archive and template creation through the picker). Final library and editor screenshots are in `/tmp/WorkoutBuddyPhase10Step5Evidence/final/`. Picker screenshots are `exercise-picker-groups.png` and `exercise-picker.png` in the parent folder. Temporary capture calls were removed. Independent re-review approved with no open findings. Manual VoiceOver and device acceptance remain with the user.

## Step 6 evidence — 2027-01-01

- Workout detail uses a wrapped Electric Lime title, slate exercise groups, aligned set summaries and rest times, and a pinned lime play control with a Start Workout caption. The blocked-start explanation remains beneath the control. The editor uses icon actions and keeps its native reorder controls and confirmations. Exercise Sets uses the shared lime numeric controls and keeps each Delete Set label and last-set protection.
- The iPhone 17 / iOS 27.0 Debug test builds passed. Across the three bundles, all 11 targeted UI tests passed. The initial `/tmp/WorkoutBuddyPhase10Step6.xcresult` passed 9/11. Independent review identified missing native navigation titles, which broke back navigation after session save. The titles were restored using the History screen pattern. The new editor test also needed to distinguish the detail Edit action from the exercise reorder toggle.
- `/tmp/WorkoutBuddyPhase10Step6Recheck.xcresult` passed 2/4, including session save and back navigation and template creation with a saved reps edit. The remaining test queries were adjusted to target the native reorder handles and the visible long heading inside the list. `/tmp/WorkoutBuddyPhase10Step6Final.xcresult` passed 2/2, verifying the long name and the invalid-name discard, bodyweight edit, reorder, save and session launch flow.
- Screenshots are in `/tmp/WorkoutBuddyPhase10Step6Evidence/`. The workout-editor capture shows the native animation as reorder mode closes. The long-title capture has dark status-bar glyphs, while the other detail capture shows white glyphs. Temporary screenshot calls were removed. Independent re-review approved the code. Settled status-bar contrast, VoiceOver and device acceptance remain manual checks.

- The action follow-up doubles the Start Workout circle to 64 pt, uses the same size for the coral Delete Workout action, and removes the circular backgrounds from the workout toolbar icons. The iPhone 17 / iOS 27.0 recheck passed 1/1 in `/tmp/WorkoutBuddyPhase10Step6Actions.xcresult`, including opening and canceling the delete confirmation, saving an edit and starting the workout. Updated screenshots are in `/tmp/WorkoutBuddyPhase10Step6Evidence/actions/`.

- The final correction restores one native toolbar circle per action and puts Delete Workout directly on graphite with the same gray caption as Start Workout. The intermediate `/tmp/WorkoutBuddyPhase10Step6NativeActions.xcresult` missed the exercise reorder gesture. The test now drags farther above the first row and holds briefly before releasing. The final Gray Caption run passed 1/1 in `/tmp/WorkoutBuddyPhase10Step6GrayCaption.xcresult`. Final screenshots are in `/tmp/WorkoutBuddyPhase10Step6Evidence/final-actions/`.

- Delete Workout now shares Start Workout’s safe-area bottom bar on existing workouts. The new-workout editor has no delete bar. The iPhone 17 / iOS 27.0 test build and `/tmp/WorkoutBuddyPhase10Step6PinnedDelete.xcresult` passed 2/2, including creation, pinned placement, delete confirmation cancellation, saving a reordered workout, and session launch. The final editor screenshot is `/tmp/WorkoutBuddyPhase10Step6Evidence/pinned-delete/workout-editor.png`.

## Acceptance and verification

- Follow AGENTS.md for builds, targeted tests and independent read-only code review. Use iPhone 17 / iOS 27.0, respect the actual deployment target and count tests from xcresult. Combine affected simulator UI checks and screenshots in one pass per step. Record paths and findings here. Full regression suites and Release build stay in CI.
- Preserve accessibility identifiers and spoken action names when replacing text. Provide at least 44 pt hit areas, adequate contrast, accessible disabled states and Dynamic Type layouts. Check long content and keyboard overlap. Leave manual acceptance and VoiceOver checks to the user.
- Reuse existing data and routing. No migrations, record formula changes, timer changes, export work, deployment changes, widget redesign or app icon changes. Recent workouts is the only new feature in this phase.
