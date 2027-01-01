import Foundation

/// Names shared by the app and the UI tests. This folder is a member of both targets, because the UI tests
/// can't import the app module; a typo then fails to compile instead of failing a test at runtime.
///
/// Foundation reads launch arguments as `-key value` pairs, so every option here takes an explicit value
/// (`-uiTesting YES`): a flag without one could swallow the next pair, such as the region overrides.
nonisolated enum UITestingContract {
    static let addWorkoutButton = "workouts.add"

    nonisolated enum Argument {
        /// Switches the app into UI-testing mode. Only the value `YES` counts.
        static let uiTesting = "-uiTesting"
        /// The seeded scenario, one of `Scenario`.
        static let scenario = "-uiTestingScenario"
        /// Where the data lives, one of `Store`.
        static let store = "-uiTestingStore"
        /// `YES` keeps the disk store and the settings suite from the previous launch.
        static let keepData = "-uiTestingKeepData"
        /// `YES` simulates denied notification permission without touching the system prompt.
        static let notificationsDenied = "-uiTestingNotificationsDenied"
        /// The value that switches a flag on.
        static let yes = "YES"
    }

    nonisolated enum Scenario {
        /// The exercise seed only. The default.
        static let empty = "empty"
        /// The two templates "Short Rests" and "Long Rests".
        static let templates = "templates"
        static let workoutList = "workoutList"
        /// The templates and a running "Long Rests" session: first set done, second skipped.
        static let inProgress = "inProgress"
        /// The templates and a running "Long Rests" session with only the first set skipped.
        static let nothingDone = "nothingDone"
        /// The templates and a finished "Long Rests" session with all sets done, waiting for Save.
        static let onSummary = "onSummary"
        /// The templates and saved "Long Rests" sessions: two today, and one on the 15th of the previous month
        /// (ended early: a changed set, a skipped set, a set never reached).
        static let history = "history"
        /// History plus an older Bench Press session and a heavier workout waiting for Save.
        static let records = "records"
        /// Weighted history and an archived bodyweight exercise outside the default range.
        static let progress = "progress"
    }

    /// The seeded templates (every scenario except `empty`).
    nonisolated enum Workout {
        static let longName = "Upper Body Strength and Conditioning with Extended Mobility Work"
        /// Rests of 10 s, 0 s and 10 s: the rest screen ends by itself.
        static let shortRests = "Short Rests"
        /// Rests of 600 s: all the time a test needs on the rest screen.
        static let longRests = "Long Rests"
    }

    nonisolated enum Store {
        /// A fresh in-memory store. The default.
        static let memory = "memory"
        /// A separate store file that survives the process, for kill-and-relaunch tests.
        static let disk = "disk"
    }

    /// Accessibility identifiers. The layer ones are container identifiers (`.accessibilityElement(children:
    /// .contain)`), so a test can tell which layer is on top: during a review and under the paused overlay the
    /// screen underneath stays in XCUITest's element tree. The others sit on leaf elements whose label is
    /// ambiguous or whose parts aren't reachable.
    nonisolated enum Identifier {
        static let tabBar = "navigation.tabs"
        static let setScreen = "session.setScreen"
        static let restScreen = "session.restScreen"
        static let review = "session.review"
        static let paused = "session.paused"
        static let summary = "session.summary"
        /// The set screen's Done ("Done" is also the keyboard's, the review badge's and the editor's).
        static let setDone = "session.setScreen.done"
        /// The paused overlay's End Workout (the confirmation has a button with the same label).
        static let pausedEndWorkout = "session.paused.endWorkout"
        /// The summary's Discard Workout (the confirmation has a button with the same label).
        static let summaryDiscardWorkout = "session.summary.discardWorkout"
        /// The large reps and kg controls, one adjustable element each (on the set screen and the review).
        static let repsControl = "session.reps"
        static let kgControl = "session.kg"
        /// The editor's exercise reordering toggle. The template behind the sheet also has an Edit button.
        static let workoutReorderExercises = "workouts.editor.reorderExercises"
        static let historyRecentSession = "history.recent.session"
        /// The session detail's Delete toolbar button (the confirmation alert has a button with the same label).
        static let historyDeleteSession = "history.detail.delete"
        /// The zero-based position keeps repeated Show Progress links distinct even for equal names.
        static func historyShowProgress(section: Int) -> String { "history.detail.progress.\(section)" }
    }

    /// The spoken forms XCUITest sees as labels and values (it matches what VoiceOver gets, not the visible text).
    nonisolated enum Spoken {
        static func position(exercise: Int, of exercises: Int, set: Int, of sets: Int) -> String {
            "Exercise \(exercise) of \(exercises), set \(set) of \(sets)"
        }
        static let volumeLabel = "Volume"
        /// The summary volume of the `templates` workouts when every set is done as planned.
        static let plannedVolume = "1,420 kilograms"
        /// The summary count line, "3 sets completed" or "1 set completed".
        static func setsCompleted(_ count: Int) -> String { "\(count) \(count == 1 ? "set" : "sets") completed" }
        /// The summary count line for sets never done or skipped, "2 sets not performed".
        static func setsNotPerformed(_ count: Int) -> String { "\(count) \(count == 1 ? "set" : "sets") not performed" }
        /// The summary count line for skipped sets, "2 sets skipped".
        static func setsSkipped(_ count: Int) -> String { "\(count) \(count == 1 ? "set" : "sets") skipped" }
        static let upNextLabel = "Up next"
        /// The "Up next" value on the rest screen after the first "Long Rests" set: the plan of Bench Press set 2.
        static let longRestsUpNextSet2 = "Bench Press, set 2, 8 reps at 62.5 kilograms"
        static let repsLabel = "Reps"
        static let weightLabel = "Weight"
        static let workoutComplete = "Workout Complete"
        static let workoutEnded = "Workout Ended"
        static let backToWorkout = "Back to Workout"
        /// The summary note when no set was done (the workout can't be saved).
        static let cannotSaveNote = "No sets were completed, so this workout can't be saved."
        /// The confirmation titles for ending a workout with done sets, and for discarding one with none.
        static let endConfirmationTitle = "End Workout?"
        static let discardConfirmationTitle = "Discard Workout?"
        /// The Workouts list row's value contains this once the workout has been done.
        static let lastDone = "Last done"
        /// The Workouts list row's value for a workout that was never done.
        static let notDoneYet = "Not done yet"
        /// The summary volume of the `templates` workouts when the last set's kg is raised by one step (40 to 42.5).
        static let plannedVolumeWithLastSetRaised = "1,440 kilograms"
        /// The recovery alert: title, the message naming the workout (curly quotes), and its buttons.
        static let recoveryTitle = "Resume Workout?"
        static func recoveryMessage(workout: String) -> String { "\u{201C}\(workout)\u{201D} was still in progress." }
        static let resume = "Resume"
        static let recoveryEndWorkout = "End Workout"
        static let recoveryDiscard = "Discard"
        /// The rest screen's countdown element starts its label with this (the value is the remaining time).
        static let restRemainingLabel = "Rest remaining"
        /// The review's status badge.
        static let statusDone = "Done"
        static let statusSkipped = "Skipped"
        /// Looking back at earlier sets: the buttons' labels. "Next Set" becomes the back button's label at the
        /// newest set, so there are then two buttons with the back label.
        static let previousSet = "Previous Set"
        static let nextSet = "Next Set"
        static let reviewSets = "Review Sets"
        static let backToCurrentSet = "Back to Current Set"
        static let backToSummary = "Back to Summary"
        static let markAsDone = "Mark as Done"
        static let markAsSkipped = "Mark as Skipped"
        /// The `inProgress` workout's sets: Bench Press 10 x 60 (done), Bench Press 8 x 62.5 (skipped), Overhead Press 8 x 40 (current).
        static let benchSet1Position = position(exercise: 1, of: 2, set: 1, of: 2)
        static let benchSet2Position = position(exercise: 1, of: 2, set: 2, of: 2)
        static let overheadPosition = position(exercise: 2, of: 2, set: 1, of: 1)
        /// The summary volume after the `inProgress` workout is finished with set 1 raised to 62.5 kg and set 2
        /// marked as done as planned: 10 x 62.5 + 8 x 62.5 + 8 x 40.
        static let volumeAfterCorrectionAndMarkDone = "1,445 kilograms"
        /// The summary volume when only the Overhead Press set (8 x 40) is done.
        static let volumeOfOverheadOnly = "320 kilograms"
    }

    /// History (`en_US` region, which the UI tests launch with). XCUITest sees the calendar's day cells as buttons
    /// labelled "Saturday, November 14" ("Today, Saturday, November 14" for today), and the month as a `Month`
    /// button whose value is "November 2026". The date formats are pinned to `en_US` and the Gregorian calendar
    /// like the launch arguments, so a test run on a Czech-region simulator still matches.
    nonisolated enum History {
        /// The calendar the tests use: the UI test runner doesn't get `-AppleLocale`, so `.current` could differ.
        static var testCalendar: Calendar {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            return calendar
        }
        /// "Saturday, November 14": the day cell's label without the "Today, " prefix (tests match it with
        /// `ENDSWITH`), the day list's navigation title and the date in the delete alert's message.
        static func dayTitle(_ date: Date, calendar: Calendar = testCalendar) -> String {
            format(date, "EEEE, MMMM d", calendar: calendar)
        }
        /// The start of the 15th of the month before `now`'s: the day of the `history` scenario's ended-early
        /// session (the scenario puts it at 18:00). Every month has a 15th, so it always exists.
        static func previousMonthFifteenth(now: Date, calendar: Calendar = testCalendar) -> Date {
            let monthStart = calendar.dateInterval(of: .month, for: now)?.start ?? now
            let previousMonth = calendar.date(byAdding: .month, value: -1, to: monthStart) ?? monthStart
            return calendar.date(byAdding: .day, value: 14, to: previousMonth) ?? previousMonth
        }
        /// The `Month` button's value.
        static func monthValue(_ date: Date, calendar: Calendar = testCalendar) -> String {
            format(date, "MMMM yyyy", calendar: calendar)
        }
        /// The calendar's navigation buttons.
        static let previousMonthIdentifier = "DatePicker.PreviousMonth"
        static let monthButtonLabel = "Month"
        /// The image the calendar draws under a day with a workout.
        static let dotIdentifier = "circlebadge.fill"
        static let tabLabel = "History"
        static let deleteAlertTitle = "Delete Workout?"
        static let deleteButton = "Delete"
        static let endedEarly = "Ended early"
        /// A day list row's label starts with the workout name and the start time: "Long Rests, 1:46 AM, 5 minutes".
        static let dayRowPrefix = "\(Workout.longRests), "
        /// The Volume row's value in the detail of the `history` session that ended early.
        static let volumeOfEndedEarlySession = "650 kilograms"
        /// The set rows of the detail, as VoiceOver reads them. The plan is added only where it differs.
        static let setDoneAsPlanned = "Set 1, 10 reps at 60 kilograms"
        static let setChangedKg = "Set 1, 10 reps at 65 kilograms, planned 10 reps at 60 kilograms"
        static let setSkipped = "Set 2, skipped, planned 8 reps at 62.5 kilograms"
        static let setNotPerformed = "Set 1, not performed, planned 8 reps at 40 kilograms"

        private static func format(_ date: Date, _ pattern: String, calendar: Calendar) -> String {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US")
            formatter.calendar = calendar
            formatter.timeZone = calendar.timeZone
            formatter.dateFormat = pattern
            return formatter.string(from: date)
        }
    }

    nonisolated enum Progress {
        static let tab = "Progress"
        static let bench = "Bench Press"
        static let archived = "Incline Push-Up with Alternating Shoulder Taps"
        static let overhead = "Overhead Press"
        static let showBench = "Show Bench Press progress"
        static let newRecords = "New Records"
        static let recordsAchieved = "Records Achieved"
        static let summaryRows = [
            "New record, Bench Press, heaviest weight, 70 kilograms",
            "New record, Bench Press, best estimated one-rep max, 93.3 kilograms",
            "New record, Bench Press, best set volume, 700 kilograms",
            "New record, Bench Press, best session volume, 1,200 kilograms",
        ]
        static let recordSet = "Set 1, 10 reps at 70 kilograms, planned 10 reps at 60 kilograms"
            + ", personal record: heaviest weight, best estimated one-rep max, best set volume"

        static func weightRecord(on date: Date, kg: Int = 70) -> String {
            "heaviest weight, \(kg) kilograms, \(shortDate(date))"
        }

        static func shortDate(_ date: Date) -> String {
            date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted,
                locale: Locale(identifier: "en_US"), calendar: History.testCalendar, timeZone: .current))
        }

        /// Always in 3M and outside 1M, regardless of the previous month's length.
        static func olderSession(now: Date, calendar: Calendar = History.testCalendar) -> Date {
            let day = calendar.date(byAdding: .day, value: -45, to: now) ?? now
            return calendar.date(bySettingHour: 18, minute: 0, second: 0, of: day) ?? day
        }
    }

    /// The `UserDefaults` suite the app reads its settings from in UI-testing mode.
    static let settingsSuiteName = "net.poukar.WorkoutBuddy.uiTesting"
}
