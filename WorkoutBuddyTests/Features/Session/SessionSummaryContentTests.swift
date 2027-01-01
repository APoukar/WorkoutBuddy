import Foundation
import Testing
@testable import WorkoutBuddy

struct SessionSummaryContentTests {
    private let t0 = Date(timeIntervalSince1970: 1_000_000)

    private func content(
        _ statuses: [SetStatus], kg: Double = 60, duration: TimeInterval = 3_900, locale: Locale = Locale(identifier: "en_US")
    ) -> SessionSummaryContent {
        let entries = statuses.enumerated().map { index, status in
            SessionSnapshot.Entry(
                id: UUID(), exerciseIndex: 0, setIndex: index, exerciseID: UUID(),
                planned: SetValues(reps: 10, kg: kg, restSeconds: 90),
                actualReps: status == .done ? 10 : nil, actualKg: status == .done ? kg : nil,
                status: status, completedAt: nil)
        }
        let snapshot = SessionSnapshot(
            startedAt: t0, endedAt: t0 + duration, exerciseCount: 1, entries: entries)
        return SessionSummaryContent(SessionStats(snapshot, now: t0 + duration), locale: locale)
    }

    @Test func completedWorkout() {
        let content = content([.done, .done, .skipped], kg: 62.5)
        #expect(content.title == "Workout Complete")
        #expect(content.durationText == "1 hr, 5 min")
        #expect(content.spokenDurationText == "1 hour, 5 minutes")
        #expect(content.volumeText == "1,250\u{00A0}kg")
        #expect(content.spokenVolumeText == "1,250 kilograms")
        #expect(content.doneCount == 2)
        #expect(content.skippedCount == 1)
        #expect(content.notPerformedCount == 0)
        #expect(content.showsTrophy)
        #expect(content.canSave)
    }

    @Test func endedEarlyWorkout() {
        let content = content([.done, .notPerformed, .notPerformed])
        #expect(content.title == "Workout Ended")
        #expect(content.doneCount == 1)
        #expect(content.skippedCount == 0)
        #expect(content.notPerformedCount == 2)
        #expect(!content.showsTrophy)
        #expect(content.canSave)
    }

    @Test func pendingSetsOfAnEndedWorkoutShowAsNotPerformed() {
        let content = content([.done, .pending, .pending])
        #expect(content.title == "Workout Ended")
        #expect(content.doneCount == 1)
        #expect(content.skippedCount == 0)
        #expect(content.notPerformedCount == 2)
        #expect(!content.showsTrophy)
        #expect(content.canSave)
    }

    @Test func workoutWithNoDoneSetCannotBeSaved() {
        let content = content([.skipped, .skipped], duration: 45)
        #expect(!content.canSave)
        #expect(content.title == "Workout Ended")
        #expect(content.durationText == "45 sec")
        #expect(content.volumeText == "0\u{00A0}kg")
        #expect(content.doneCount == 0)
        #expect(content.skippedCount == 2)
        #expect(content.notPerformedCount == 0)
        #expect(!content.showsTrophy)
    }

    @Test func completedBodyweightWorkoutShowsZeroSkippedAndZeroVolume() {
        let summary = content([.done], kg: 0)
        #expect(summary.showsTrophy)
        #expect(summary.skippedCount == 0)
        #expect(summary.spokenVolumeText == "0 kilograms")
        #expect(summary.records.isEmpty)
    }

    @Test func endingEarlyWithSkippedSetsKeepsAllThreeCounts() {
        let summary = content([.done, .skipped, .pending])
        #expect(!summary.showsTrophy)
        #expect(summary.doneCount == 1)
        #expect(summary.skippedCount == 1)
        #expect(summary.notPerformedCount == 1)
    }

    @Test func numbersFollowTheLocale() {
        let czech = Locale(identifier: "en_CZ")
        let content = content([.done, .done, .done], kg: 62.5, locale: czech)
        #expect(content.volumeText == Formatters.volume(1_875, locale: czech))
        #expect(content.volumeText != Formatters.volume(1_875, locale: Locale(identifier: "en_US")))
    }

    // MARK: New records

    private let bench = UUID()

    private func snapshot(
        _ sets: [(reps: Int, kg: Double, status: SetStatus)], exercise: UUID? = nil, start: Date? = nil
    ) -> SessionSnapshot {
        let entries = sets.enumerated().map { index, set in
            SessionSnapshot.Entry(
                id: UUID(), exerciseIndex: 0, setIndex: index, exerciseID: exercise ?? bench,
                planned: SetValues(reps: set.reps, kg: set.kg, restSeconds: 90),
                actualReps: set.status == .done ? set.reps : nil, actualKg: set.status == .done ? set.kg : nil,
                status: set.status, completedAt: nil)
        }
        return SessionSnapshot(startedAt: start ?? t0, endedAt: (start ?? t0) + 3_000, exerciseCount: 1, entries: entries)
    }

    private func past(_ reps: Int, _ kg: Double, daysBefore: Double = 1, exercise: UUID? = nil) -> ExercisePerformance {
        ExercisePerformance(
            exerciseID: exercise ?? bench, sessionID: UUID(), startedAt: t0 - daysBefore * 86_400,
            sets: [.init(id: UUID(), reps: reps, kg: kg)])
    }

    private func recordContent(
        _ snapshot: SessionSnapshot, history: [ExercisePerformance], locale: Locale = Locale(identifier: "en_US")
    ) -> SessionSummaryContent {
        SessionSummaryContent(
            SessionStats(snapshot, now: snapshot.endedAt ?? t0), snapshot: snapshot, sessionID: UUID(),
            history: history, names: [bench: "Bench Press"], locale: locale)
    }

    @Test func noRecordsWithoutHistory() {
        #expect(recordContent(snapshot([(10, 60, .done)]), history: []).records.isEmpty)
    }

    @Test func noRecordsWithoutSnapshot() {
        #expect(content([.done]).records.isEmpty)
    }

    @Test func oneHeavierSetGivesAllFourRowsInOrder() {
        let content = recordContent(snapshot([(10, 70, .done)]), history: [past(10, 60)])
        #expect(content.records.map(\.kind) == RecordKind.allCases)
        #expect(content.records.map(\.exerciseName) == Array(repeating: "Bench Press", count: 4))
        #expect(content.records.map(\.detailText) == [
            "Heaviest weight · 70\u{00A0}kg", "Best estimated 1RM · 93.3\u{00A0}kg",
            "Best set volume · 700\u{00A0}kg", "Best session volume · 700\u{00A0}kg",
        ])
        #expect(content.records[0].spokenText == "New record, Bench Press, heaviest weight, 70 kilograms")
        #expect(content.records[1].spokenText.contains("best estimated one-rep max"))
        #expect(!content.records[1].spokenText.contains("1RM"))
    }

    @Test func tiesGiveNoRows() {
        #expect(recordContent(snapshot([(10, 60, .done)]), history: [past(10, 60)]).records.isEmpty)
    }

    @Test func bodyweightGivesNoRows() {
        #expect(recordContent(snapshot([(10, 0, .done)]), history: [past(10, 0)]).records.isEmpty)
    }

    @Test func firstTimeOfAnExerciseIsTheBaseline() {
        let other = UUID()
        let content = recordContent(snapshot([(10, 70, .done)]), history: [past(10, 20, exercise: other)])
        #expect(content.records.isEmpty)
    }

    @Test func skippedSetsDontCount() {
        let content = recordContent(snapshot([(10, 60, .done), (10, 100, .skipped)]), history: [past(10, 60)])
        #expect(content.records.isEmpty)
    }

    @Test func aSummaryThatCannotBeSavedHasNoRows() {
        let content = recordContent(snapshot([(10, 100, .skipped)]), history: [past(10, 60)])
        #expect(!content.canSave)
        #expect(content.records.isEmpty)
    }

    @Test func aLaterHistorySessionIsNotComparedAgainst() {
        // The only history session started after this one, so for this one it's the baseline.
        let content = recordContent(snapshot([(10, 70, .done)]), history: [past(10, 90, daysBefore: -1)])
        #expect(content.records.isEmpty)
        // An earlier weaker one plus a later stronger one: only the earlier counts.
        let both = recordContent(snapshot([(10, 70, .done)]), history: [past(10, 60), past(10, 90, daysBefore: -1)])
        #expect(both.records.map(\.kind) == RecordKind.allCases)
    }

    @Test func valuesAreRoundedBeforeTheyAreShown() {
        // 13.5 kg x 3 reps: Epley 14.85 shows as 14.8 (the rounded value), and beats 14.7.
        let content = recordContent(snapshot([(3, 13.5, .done)]), history: [past(3, 13.4)])
        let oneRepMax = content.records.first { $0.kind == .estimatedOneRepMax }
        #expect(oneRepMax?.detailText == "Best estimated 1RM · 14.8\u{00A0}kg")
    }

    @Test func recordTextsFollowTheLocale() {
        let czech = Locale(identifier: "en_CZ")
        let content = recordContent(snapshot([(10, 62.5, .done)]), history: [past(10, 60)], locale: czech)
        #expect(content.records[0].detailText == "Heaviest weight · \(Formatters.volume(62.5, locale: czech))")
        #expect(content.records[0].detailText != "Heaviest weight · \(Formatters.volume(62.5, locale: Locale(identifier: "en_US")))")
        #expect(content.records[0].spokenText == "New record, Bench Press, heaviest weight, \(Formatters.kg(62.5, locale: czech)) kilograms")
    }
}
