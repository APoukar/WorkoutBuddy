import Foundation

/// The current best of one record kind, and when it was first reached.
nonisolated struct RecordBest: Equatable, Sendable {
    /// Rounded to 0.1 kg (see `RecordRules.rounded(_:)`). Always > 0.
    var value: Double
    /// The start of the first session that reached `value`.
    var date: Date
    var sessionID: UUID
}

/// The records a session holds, for the session detail's badges.
nonisolated struct RecordBadges: Equatable, Sendable {
    /// Per set ID, the set-level kinds that set holds (in `RecordKind` order). Sets with none are absent.
    var setKinds: [UUID: [RecordKind]] = [:]
    /// The exercises whose session volume is a record in this session.
    var sessionVolumeExerciseIDs: Set<UUID> = []
}

/// The personal record rules (F8). A value of 0 never counts, a record must be strictly greater than the best
/// of every earlier session, and the first time an exercise is done is the baseline, not a record.
nonisolated enum RecordRules {
    /// Epley estimate of the one-rep max: `kg × (1 + reps / 30)`. Used for 1 rep as well.
    static func epley(reps: Int, kg: Double) -> Double {
        kg * (1 + Double(reps) / 30)
    }

    /// Rounds to 0.1 kg, half to even. Records are compared and displayed through it, so a shown "54.2 kg" can
    /// never beat a shown "54.3 kg". Always format the rounded result, never the raw value: `Formatters.kg`
    /// rounds the double's exact decimal value, which can differ from this (13.5 kg x 3 reps Epley is
    /// 14.850000000000001, shown "14.9" raw but 14.8 here). Formatting an already-rounded value shows it exactly.
    static func rounded(_ value: Double) -> Double {
        (value * 10).rounded(.toNearestOrEven) / 10
    }

    // MARK: Per performance

    /// The (rounded) value of a set for a set-level kind. 0 for `bestSessionVolume`.
    static func value(of kind: RecordKind, for set: ExercisePerformance.DoneSet) -> Double {
        switch kind {
        case .heaviestWeight: rounded(set.kg)
        case .estimatedOneRepMax: rounded(epley(reps: set.reps, kg: set.kg))
        case .bestSetVolume: rounded(Double(set.reps) * set.kg)
        case .bestSessionVolume: 0
        }
    }

    /// The (rounded) best of `kind` in one performance; 0 when there's no value (for instance Bodyweight).
    static func value(of kind: RecordKind, in performance: ExercisePerformance) -> Double {
        switch kind {
        case .bestSessionVolume:
            rounded(performance.sets.reduce(0) { $0 + Double($1.reps) * $1.kg })
        default:
            performance.sets.map { value(of: kind, for: $0) }.max() ?? 0
        }
    }

    /// The set holding a set-level best: the **first** set reaching it. `nil` for the session volume kind
    /// and when the best is 0.
    static func setID(holding kind: RecordKind, in performance: ExercisePerformance) -> UUID? {
        guard kind.isSetLevel else { return nil }
        let best = value(of: kind, in: performance)
        guard best > 0 else { return nil }
        return performance.sets.first { value(of: kind, for: $0) == best }?.id
    }

    // MARK: Order

    /// Session A is earlier than B when it started earlier, or the starts are equal and A's ID sorts first
    /// (the tie-break of `HistoryRules.sessions(on:)`).
    static func isEarlier(_ a: ExercisePerformance, than b: ExercisePerformance) -> Bool {
        a.startedAt != b.startedAt ? a.startedAt < b.startedAt : a.sessionID.uuidString < b.sessionID.uuidString
    }

    // MARK: Across sessions

    /// The current best per kind with the date of the first session that reached it. Kinds with no value > 0
    /// are absent. `performances` should be of one exercise; any order.
    static func bests(of performances: [ExercisePerformance]) -> [RecordKind: RecordBest] {
        var result: [RecordKind: RecordBest] = [:]
        for performance in performances.sorted(by: { isEarlier($0, than: $1) }) {
            for kind in RecordKind.allCases {
                let value = value(of: kind, in: performance)
                guard value > 0, value > (result[kind]?.value ?? 0) else { continue }
                result[kind] = RecordBest(value: value, date: performance.startedAt, sessionID: performance.sessionID)
            }
        }
        return result
    }

    /// The kinds `performance` beats, in `RecordKind` order, compared only against the performances of the same
    /// exercise that are earlier than it (itself is ignored). A kind with no earlier value > 0 is the baseline,
    /// not a record.
    static func newRecords(in performance: ExercisePerformance, among others: [ExercisePerformance]) -> [RecordKind] {
        let earlier = others.filter {
            $0.exerciseID == performance.exerciseID && $0.sessionID != performance.sessionID
                && isEarlier($0, than: performance)
        }
        let previous = bests(of: earlier)
        return RecordKind.allCases.filter { kind in
            guard let before = previous[kind]?.value else { return false }
            return value(of: kind, in: performance) > before
        }
    }

    /// The badges of the session `sessionID`: for each of its performances in `all`, the records it set
    /// ("a record when it was set": later sessions don't remove them). A set-level record goes to the first
    /// set reaching the session's best.
    static func badges(for sessionID: UUID, in all: [ExercisePerformance]) -> RecordBadges {
        var badges = RecordBadges()
        for performance in all where performance.sessionID == sessionID {
            for kind in newRecords(in: performance, among: all) {
                if kind.isSetLevel {
                    if let id = setID(holding: kind, in: performance) { badges.setKinds[id, default: []].append(kind) }
                } else {
                    badges.sessionVolumeExerciseIDs.insert(performance.exerciseID)
                }
            }
        }
        return badges
    }
}
