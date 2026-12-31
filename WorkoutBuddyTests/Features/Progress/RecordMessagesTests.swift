import Foundation
import Testing
@testable import WorkoutBuddy

struct RecordMessagesTests {
    private let us = Locale(identifier: "en_US")
    private let czech = Locale(identifier: "en_CZ")

    @Test func titlesAndShortTitles() {
        #expect(RecordKind.allCases.map(RecordMessages.title) == [
            "Heaviest weight", "Best estimated 1RM", "Best set volume", "Best session volume",
        ])
        #expect(RecordMessages.shortTitle(.estimatedOneRepMax) == "Est. 1RM")
        #expect(RecordMessages.shortTitle(.heaviestWeight) == "Heaviest weight")
    }

    @Test func spokenTitlesNeverSayOneRM() {
        for kind in RecordKind.allCases { #expect(!RecordMessages.spokenTitle(kind).contains("1RM")) }
        #expect(RecordMessages.spokenTitle(.estimatedOneRepMax) == "best estimated one-rep max")
    }

    @Test func detailAndSpokenText() {
        #expect(RecordMessages.detailText(.heaviestWeight, value: 70, locale: us) == "Heaviest weight · 70\u{00A0}kg")
        #expect(
            RecordMessages.spokenText(exerciseName: "Bench Press", kind: .heaviestWeight, value: 70, locale: us)
                == "New record, Bench Press, heaviest weight, 70 kilograms")
        #expect(
            RecordMessages.spokenText(exerciseName: "Squat", kind: .estimatedOneRepMax, value: 86.7, locale: us)
                == "New record, Squat, best estimated one-rep max, 86.7 kilograms")
    }

    @Test func valuesFollowTheLocale() {
        #expect(RecordMessages.valueText(86.7, locale: us) == "86.7\u{00A0}kg")
        #expect(RecordMessages.valueText(86.7, locale: czech) == Formatters.volume(86.7, locale: czech))
        #expect(RecordMessages.valueText(1_150.5, locale: us) == "1,150.5\u{00A0}kg")
        #expect(RecordMessages.spokenValue(86.7, locale: czech) == "\(Formatters.kg(86.7, locale: czech)) kilograms")
    }

    @Test func roundedValueIsShownExactly() {
        // 13.5 kg x 3 reps Epley is 14.850000000000001: raw it would read "14.9", rounded it is 14.8.
        let set = ExercisePerformance.DoneSet(id: UUID(), reps: 3, kg: 13.5)
        let value = RecordRules.value(of: .estimatedOneRepMax, for: set)
        #expect(RecordMessages.valueText(value, locale: us) == "14.8\u{00A0}kg")
    }

    @Test func rowsFollowExerciseThenKindOrder() {
        let a = UUID(), b = UUID()
        let t = Date(timeIntervalSince1970: 1_000_000)
        func perf(_ exercise: UUID, _ kg: Double, day: Double) -> ExercisePerformance {
            ExercisePerformance(
                exerciseID: exercise, sessionID: UUID(), startedAt: t + day * 86_400,
                sets: [.init(id: UUID(), reps: 10, kg: kg)])
        }
        let history = [perf(a, 50, day: -2), perf(b, 20, day: -1)]
        let rows = RecordMessages.rows(
            for: [perf(a, 60, day: 0), perf(b, 30, day: 0)], among: history, names: [a: "Bench Press"], locale: us)
        #expect(rows.map(\.exerciseName) == ["Bench Press", "Bench Press", "Bench Press", "Bench Press",
                                             "Exercise", "Exercise", "Exercise", "Exercise"])
        #expect(rows.prefix(4).map(\.kind) == RecordKind.allCases)
        #expect(Set(rows.map(\.id)).count == 8)
        #expect(rows[0].detailText == "Heaviest weight · 60\u{00A0}kg")
    }
}
