# WorkoutBuddy in Codex

## Working agreement

Use this workflow for Codex even when older plans or Claude role files describe different agent assignments or repeated test runs. Keep the approved plan’s scope, acceptance criteria and required checks.

1. **Resume.** Prefer a fresh chat for each substantial step. Check Git status, recent commits, the current plan’s status and review decisions, then read the relevant requirements in `FEATURES.md` and the step in `docs/plans/`. Preserve unrelated changes. Keep progress updates brief and focused on milestones.
2. **Plan.** For a new phase, write a numbered plan in `docs/plans/phase-<N>-<name>.md`. Have an independent architect-reviewer check it. Discuss findings with the user before revising the plan.
3. **Implement directly.** The main session writes the code and tests, handles setup and applies agreed fixes. Work one approved step at a time. Discuss design deviations with the user and leave manual checks to them.
4. **Verify once.** Run the planned builds and targeted tests. Combine simulator checks and requested screenshots in one pass when possible. Share concise results and paths to evidence. Repeat affected checks after changes, to investigate failures or uncertainty, or when the plan requires repeated runs.
5. **Review independently.** Use a separate, read-only code-reviewer for every implementation step. Give the reviewer a fresh context with the plan path, step, change summary and verification evidence. Have it inspect the actual diff and new files, check the evidence and independently investigate gaps or risks. Avoid duplicate builds and tests. Use the relevant `.claude/agents/` reviewer checklist and report format, ignoring Claude-specific settings. Present findings to the user before fixes and have the reviewer recheck the affected changes.
6. **Hand off and commit.** Keep the phase plan current with decisions, verification results, open issues and the next step so a new chat can resume. Only the main session may commit. **Wait for explicit user approval before every commit**, including plans and documentation. Keep one commit per step, including related plan changes, named like `Phase 6, step 4: Show records in session detail`. Never push without authorization.

The following project conventions are adapted from CLAUDE.md. Keep them aligned when project settings change.

## Project
WorkoutBuddy is an iPhone-only SwiftUI app: minimum iOS 18, SwiftData, local-only (no sync), English UI, weights in kg. `FEATURES.md` is the product spec. It defines features F1–F9, the data model (§4), what's out of scope (§5), defaults chosen for open points (§6) and the implementation phases (§7). Work is planned and built phase by phase from it.

## Build and test
Scheme `WorkoutBuddy`, project `WorkoutBuddy.xcodeproj`. There is no linter configured.

```sh
# Build
xcodebuild build -project WorkoutBuddy.xcodeproj -scheme WorkoutBuddy -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' -quiet

# Run all unit tests
xcodebuild test -project WorkoutBuddy.xcodeproj -scheme WorkoutBuddy -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' -quiet -only-testing:WorkoutBuddyTests

# Run one suite or one test
xcodebuild test -project WorkoutBuddy.xcodeproj -scheme WorkoutBuddy -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' -quiet -only-testing:WorkoutBuddyTests/<SuiteName>/<testName()>

# Run the UI tests
xcodebuild test -project WorkoutBuddy.xcodeproj -scheme WorkoutBuddy -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' -quiet -only-testing:WorkoutBuddyUITests

# Check one UI test class for flakiness (stops at the first failure)
xcodebuild test -project WorkoutBuddy.xcodeproj -scheme WorkoutBuddy -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' -quiet -only-testing:WorkoutBuddyUITests/<ClassName> -test-iterations 3 -run-tests-until-failure
```

Tests and manual checks run on iOS 27 only (the user's decision, 2026-11-12: the app is for their own iPhone, which runs iOS 27). The deployment target is still iOS 18 (raising it to 27 is a planned task in `FEATURES.md` §7), so the compiler still requires `if #available` around newer APIs, but the `else` branch needs no real iOS 18 fallback: keep it as small as possible (nothing, or the simplest thing that compiles). If a minimum-OS check is ever needed, use `-destination 'platform=iOS Simulator,name=iPhone 16,OS=18.2'` with `-parallel-testing-enabled NO` (otherwise cloning the simulator sometimes fails).

A plain `xcodebuild test` without `-only-testing` runs both the unit and the UI tests. For view or UI test changes, include UI checks on iOS 27 in the verification pass. Follow the approved phase plan for local test scope when it reserves full runs for CI. Count tests from the `.xcresult` (`xcrun xcresulttool get test-results summary --path <bundle>`), not the console log.

**CI:** `.github/workflows/ci.yml` builds the app (Debug, plus a Release build to catch code that only compiles in Debug), then runs the unit tests and the UI tests as separate steps on the same simulator, on every pull request and every push to `main`. The UI tests run even if the unit tests failed, so both results show. It runs on GitHub's `xcode-27` runner, using iPhone 17 on the latest iOS simulator. CI doesn't test on iOS 18, and neither do local runs (see above). If a test fails, the `.xcresult` bundles (`UnitTests` and `UITests`) are uploaded as run artifacts.

## Install on a physical iPhone

When asked to install or reinstall the current workspace on the paired iPhone, run `./scripts/install-iphone.sh` from the repository root. Run it with access to Xcode signing and CoreDevice, using execution approval if the sandbox blocks them. The script builds a signed Debug app and installs it over the existing app.

The script reads `.workoutbuddy-install.local` at the repository root. This file is Git-ignored. If it is missing, use the Xcode signing team that can provision the app and widget and the physical iPhone UDID shown by `xcrun devicectl list devices`. Write the values as unquoted assignments, one per line:

```sh
WORKOUTBUDDY_DEVELOPMENT_TEAM=<signing team ID>
WORKOUTBUDDY_DEVICE_UDID=<physical iPhone UDID>
```

Keep actual values in the local file. The signing team is applied for the build through a command-line override.

## Project setup
- Targets: `WorkoutBuddy` (app, `net.poukar.WorkoutBuddy`), `WorkoutBuddyTests` (unit tests, hosted in the app), `WorkoutBuddyUITests` (XCUITest UI tests, not parallelized; see `docs/plans/ui-tests.md`) and `WorkoutBuddyWidgetsExtension` (widget extension for the Live Activity, `net.poukar.WorkoutBuddy.WorkoutBuddyWidgets`, sources in `WorkoutBuddyWidgets/`, embedded in the app and built by the `WorkoutBuddy` scheme). The app has `NSSupportsLiveActivities`.
- `WorkoutBuddy/`, `WorkoutBuddyTests/`, `WorkoutBuddyUITests/` and `WorkoutBuddyWidgets/` are **synchronized folders**: any file added under them joins the target automatically (the extension's `Info.plist` is excluded by an exception set). `UITestingContract/` is a synchronized folder in **both** the app and the UI test target, for names both sides need (launch arguments, scenarios, accessibility identifiers). `LiveActivityContract/` is one in **both** the app and the widget extension, for the Live Activity's attributes and content (the unit tests reach it through the app). Don't edit `project.pbxproj` to add files.
- All four targets use Swift 6 language mode with **default actor isolation set to `MainActor`** and Approachable Concurrency. Types and functions are `@MainActor` unless marked `nonisolated`; mark pure logic `nonisolated` when it must run off the main actor.
- Unit tests use Swift Testing (`import Testing`, `@Test`, `#expect`). SwiftData tests use an in-memory `ModelContainer`.
- UI tests use XCTest (`XCUIApplication` needs `XCTestCase`). Test classes are `nonisolated` (the `XCTestCase` initializers and `setUp` are), and the test methods are `@MainActor`.
- Portrait only. Any API newer than iOS 18 needs `if #available` (the compiler requires it while the target is iOS 18), but no designed iOS 18 fallback: the `else` branch stays minimal.

## Rules that span the whole app
These come from `FEATURES.md` and affect most features, so keep them in mind even when a change looks local:
- **Soft delete:** exercises are archived and workouts are soft-deleted, never removed, so history and charts keep working. Pickers and lists hide archived or deleted records, but **lookups by ID must not filter them out**.
- **Names are never copied** into sessions. They're always looked up through references.
- **Sessions copy the planned numbers** (reps, kg, rest), because templates can change later.
- **Name uniqueness** is case-insensitive and applies only among active records.
- **Timers** are calculated from stored timestamps, not by counting ticks. Session progress is saved after every action, so a killed app can resume.
- SwiftData relationships are unordered, so ordered children (exercises in a workout, sets in an exercise) need an explicit order field.
