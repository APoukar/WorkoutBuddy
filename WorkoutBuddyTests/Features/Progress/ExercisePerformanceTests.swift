import Foundation
import Testing
@testable import WorkoutBuddy

struct ExercisePerformanceTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func entry(
        _ exercise: UUID?, index: Int, status: SetStatus = .done, planned: (Int, Double) = (5, 50),
        actual: (Int, Double)? = nil
    ) -> SessionSnapshot.Entry {
        SessionSnapshot.Entry(
            id: UUID(), exerciseIndex: index, setIndex: 0, exerciseID: exercise,
            planned: SetValues(reps: planned.0, kg: planned.1, restSeconds: 60),
            actualReps: actual?.0, actualKg: actual?.1, status: status, completedAt: nil)
    }

    private func snapshot(_ entries: [SessionSnapshot.Entry]) -> SessionSnapshot {
        SessionSnapshot(startedAt: start, exerciseCount: 2, entries: entries)
    }

    @Test func usesDoneSetsWithActualValues() {
        let bench = UUID()
        let done = entry(bench, index: 0, planned: (5, 50), actual: (8, 52.5))
        let skipped = entry(bench, index: 0, status: .skipped, actual: (9, 99))
        let notPerformed = entry(bench, index: 0, status: .notPerformed)
        let pending = entry(bench, index: 0, status: .pending)
        let sessionID = UUID()
        let result = ExercisePerformance.performances(
            of: snapshot([done, skipped, notPerformed, pending]), sessionID: sessionID)
        #expect(
            result == [
                ExercisePerformance(
                    exerciseID: bench, sessionID: sessionID, startedAt: start,
                    sets: [.init(id: done.id, reps: 8, kg: 52.5)])
            ])
    }

    @Test func fallsBackToThePlanWithoutActualValues() {
        let bench = UUID()
        let done = entry(bench, index: 0, planned: (5, 50))
        let result = ExercisePerformance.performances(of: snapshot([done]), sessionID: UUID())
        #expect(result.first?.sets == [.init(id: done.id, reps: 5, kg: 50)])
    }

    @Test func exerciseWithOnlySkippedSetsGivesNone() {
        let bench = UUID()
        let entries = [entry(bench, index: 0, status: .skipped), entry(bench, index: 0, status: .notPerformed)]
        #expect(ExercisePerformance.performances(of: snapshot(entries), sessionID: UUID()).isEmpty)
    }

    @Test func exerciseWithoutIDGivesNone() {
        #expect(ExercisePerformance.performances(of: snapshot([entry(nil, index: 0)]), sessionID: UUID()).isEmpty)
    }

    @Test func exercisesAreKeptApartInOrder() {
        let bench = UUID(), squat = UUID()
        let a = entry(bench, index: 0), b = entry(bench, index: 0), c = entry(squat, index: 1)
        let result = ExercisePerformance.performances(of: snapshot([a, b, c]), sessionID: UUID())
        #expect(result.map(\.exerciseID) == [bench, squat])
        #expect(result[0].sets.map(\.id) == [a.id, b.id])
        #expect(result[1].sets.map(\.id) == [c.id])
    }

    @Test func sameExerciseAtTwoPositionsGivesOnePerformance() {
        let bench = UUID(), squat = UUID()
        let a = entry(bench, index: 0), b = entry(squat, index: 1), c = entry(bench, index: 2)
        let result = ExercisePerformance.performances(of: snapshot([a, b, c]), sessionID: UUID())
        #expect(result.count == 2)
        #expect(result.first { $0.exerciseID == bench }?.sets.map(\.id) == [a.id, c.id])
        #expect(result.first { $0.exerciseID == squat }?.sets.map(\.id) == [b.id])
    }

    @Test func skippedExerciseIsLeftOutButOthersStay() {
        let bench = UUID(), squat = UUID()
        let entries = [entry(bench, index: 0, status: .skipped), entry(squat, index: 1)]
        let result = ExercisePerformance.performances(of: snapshot(entries), sessionID: UUID())
        #expect(result.map(\.exerciseID) == [squat])
    }

    @Test func carriesSessionIDAndStart() {
        let id = UUID()
        let result = ExercisePerformance.performances(of: snapshot([entry(UUID(), index: 0)]), sessionID: id)
        #expect(result.first?.sessionID == id)
        #expect(result.first?.startedAt == start)
    }
}
