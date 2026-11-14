import Foundation

/// What one exercise did in one finished session: its done sets with their actual reps and kg. A value copy,
/// so the record rules are pure and need no SwiftData.
nonisolated struct ExercisePerformance: Equatable, Sendable {
    /// One done set.
    struct DoneSet: Equatable, Sendable {
        var id: UUID
        var reps: Int
        var kg: Double
    }

    var exerciseID: UUID
    var sessionID: UUID
    var startedAt: Date
    /// The done sets, in session order. Never empty when built by `performances(of:sessionID:)`.
    var sets: [DoneSet]

    /// The one way to turn a session's sets into performances: one per exercise with at least one done set
    /// and a known exercise ID, in the order the exercises first appear. Skipped, not-performed and pending
    /// sets never count. A done set always has actual values; the plan is only a defensive fallback.
    static func performances(of snapshot: SessionSnapshot, sessionID: UUID) -> [ExercisePerformance] {
        var order: [UUID] = []
        var setsByExercise: [UUID: [DoneSet]] = [:]
        for entry in snapshot.entries where entry.status == .done {
            guard let exerciseID = entry.exerciseID else { continue }
            if setsByExercise[exerciseID] == nil { order.append(exerciseID) }
            setsByExercise[exerciseID, default: []].append(
                DoneSet(
                    id: entry.id,
                    reps: entry.actualReps ?? entry.planned.reps,
                    kg: entry.actualKg ?? entry.planned.kg))
        }
        return order.map {
            ExercisePerformance(
                exerciseID: $0, sessionID: sessionID, startedAt: snapshot.startedAt, sets: setsByExercise[$0] ?? [])
        }
    }
}
