import Foundation
import SwiftData

/// Reads the performances records are derived from: every exercise's done sets in the finished sessions
/// (`HistoryLibrary.finishedDescriptor()`, the one definition of history), oldest session first.
/// Records are never stored, so a deleted session simply stops contributing.
@MainActor
struct RecordsLibrary {
    let context: ModelContext

    /// The performances of the finished sessions, optionally only those of `exerciseIDs` (nil = all).
    /// Archived exercises and sessions of soft-deleted templates are included. A failed fetch is logged and
    /// gives an empty result, so records just don't show.
    func performances(exerciseIDs: Set<UUID>? = nil) -> [ExercisePerformance] {
        if let exerciseIDs, exerciseIDs.isEmpty { return [] }
        let sessions: [WorkoutSession]
        do {
            sessions = try HistoryLibrary(context: context).finishedSessions()
        } catch {
            ErrorLogging.log(error, action: "Load history for records", category: "progress")
            return []
        }
        let sessionLibrary = SessionLibrary(context: context)
        var result: [ExercisePerformance] = []
        for session in sessions {
            // Skip sessions without a requested exercise before loading their sets.
            if let exerciseIDs,
               !session.orderedExercises.contains(where: { $0.exercise.map { exerciseIDs.contains($0.id) } ?? false }) {
                continue
            }
            let performances = ExercisePerformance.performances(
                of: sessionLibrary.snapshot(of: session), sessionID: session.id)
            result += exerciseIDs.map { ids in performances.filter { ids.contains($0.exerciseID) } } ?? performances
        }
        return result
    }
}
