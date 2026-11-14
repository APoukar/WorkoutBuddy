import Foundation

/// The four personal records of an exercise (F8), in spec order.
nonisolated enum RecordKind: CaseIterable, Hashable, Sendable {
    /// The highest kg in a done set.
    case heaviestWeight
    /// The best Epley estimate `kg × (1 + reps / 30)` over the done sets.
    case estimatedOneRepMax
    /// The best reps × kg of a single set.
    case bestSetVolume
    /// The best Σ reps × kg of the exercise within one session.
    case bestSessionVolume

    /// Whether the record belongs to one set (the others belong to the whole session).
    var isSetLevel: Bool { self != .bestSessionVolume }
}
