import Foundation
import SwiftData
import Testing
@testable import WorkoutBuddy

@MainActor
struct RecordsLibraryTests {
    private let t0 = SessionFixture.t0
    private let day: TimeInterval = 86_400

    private func records(_ f: SessionFixture) -> RecordsLibrary { RecordsLibrary(context: f.context) }

    /// Does all three sets and saves.
    @discardableResult
    private func savedSession(_ f: SessionFixture, at start: Date) throws -> WorkoutSession {
        let (session, ids) = try f.start(at: start)
        try f.lib.completeSet(in: session, setID: ids[0], reps: 10, kg: 60, now: start + 10)
        try f.lib.skipRest(in: session, now: start + 11)
        try f.lib.completeSet(in: session, setID: ids[1], reps: 8, kg: 62.5, now: start + 20)
        try f.lib.completeSet(in: session, setID: ids[2], reps: 5, kg: 100, now: start + 30)
        try f.lib.save(session)
        return session
    }

    @Test func emptyHistoryGivesNothing() throws {
        let f = try SessionFixture.make()
        #expect(records(f).performances().isEmpty)
    }

    @Test func finishedSessionsGivePerformancesOldestFirst() throws {
        let f = try SessionFixture.make()
        let later = try savedSession(f, at: t0 + 2 * day)
        let earlier = try savedSession(f, at: t0 + day)
        let result = records(f).performances()
        #expect(result.map(\.sessionID) == [earlier.id, earlier.id, later.id, later.id])
        #expect(result.map(\.exerciseID) == [f.bench.id, f.squat.id, f.bench.id, f.squat.id])
        #expect(result[0].sets.map(\.kg) == [60, 62.5])
        #expect(result[0].sets.map(\.reps) == [10, 8])
        #expect(result[1].sets.map(\.kg) == [100])
    }

    @Test func inProgressSessionsAreExcluded() throws {
        let f = try SessionFixture.make()
        let saved = try savedSession(f, at: t0 + day)

        // Waiting for Save: finished but still in progress.
        let (waiting, ids) = try f.start(at: t0 + 2 * day)
        try f.lib.completeSet(in: waiting, setID: ids[0], reps: 10, kg: 60, now: t0 + 2 * day + 10)
        try f.lib.skipRest(in: waiting, now: t0 + 2 * day + 11)
        try f.lib.endEarly(in: waiting, now: t0 + 2 * day + 20)
        #expect(waiting.status == .inProgress)
        #expect(Set(records(f).performances().map(\.sessionID)) == [saved.id])

        try f.lib.discard(waiting)
        // Running.
        let (running, runningIDs) = try f.start(at: t0 + 3 * day)
        try f.lib.completeSet(in: running, setID: runningIDs[0], reps: 10, kg: 60, now: t0 + 3 * day + 10)
        #expect(Set(records(f).performances().map(\.sessionID)) == [saved.id])
    }

    @Test func exerciseIDsFilter() throws {
        let f = try SessionFixture.make()
        try savedSession(f, at: t0 + day)
        #expect(records(f).performances(exerciseIDs: [f.squat.id]).map(\.exerciseID) == [f.squat.id])
        #expect(records(f).performances(exerciseIDs: [f.bench.id, f.squat.id]).count == 2)
        #expect(records(f).performances(exerciseIDs: []).isEmpty)
        #expect(records(f).performances(exerciseIDs: [UUID()]).isEmpty)
        #expect(records(f).performances(exerciseIDs: nil).count == 2)
    }

    @Test func archivedExerciseAndSoftDeletedTemplateAreIncluded() throws {
        let f = try SessionFixture.make()
        try savedSession(f, at: t0 + day)
        try WorkoutLibrary(context: f.context).softDelete(f.workout)
        try ExerciseLibrary(context: f.context).archive(f.bench)
        let result = records(f).performances(exerciseIDs: [f.bench.id])
        #expect(result.count == 1)
        #expect(result[0].exerciseID == f.bench.id)
    }

    @Test func deletingASessionRemovesItsPerformances() throws {
        let f = try SessionFixture.make()
        let first = try savedSession(f, at: t0 + day)
        let second = try savedSession(f, at: t0 + 2 * day)
        try HistoryLibrary(context: f.context).delete(first)
        let result = records(f).performances()
        #expect(result.count == 2)
        #expect(Set(result.map(\.sessionID)) == [second.id])
    }

    @Test func notPerformedSetsAreLeftOut() throws {
        let f = try SessionFixture.make()
        let (session, ids) = try f.start(at: t0 + day)
        try f.lib.completeSet(in: session, setID: ids[0], reps: 10, kg: 60, now: t0 + day + 10)
        try f.lib.skipRest(in: session, now: t0 + day + 11)
        try f.lib.endEarly(in: session, now: t0 + day + 20)
        try f.lib.save(session)
        let result = records(f).performances()
        #expect(result.count == 1)
        #expect(result[0].exerciseID == f.bench.id)
        #expect(result[0].sets.count == 1)
    }
}
