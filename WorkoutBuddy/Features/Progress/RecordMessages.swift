import Foundation

/// The texts of the personal records (F8). Pure, so they can be unit tested. Values passed in must come from
/// `RecordRules.value(of:in:)` (already rounded to 0.1 kg), never a raw double. Spoken forms say
/// "best estimated one-rep max", never "1RM".
nonisolated enum RecordMessages {
    /// One new record of one exercise, for the summary and session detail.
    struct Row: Equatable, Hashable, Sendable, Identifiable {
        var exerciseID: UUID
        var kind: RecordKind
        var exerciseName: String
        /// "Heaviest weight · 70 kg"
        var detailText: String
        /// "New record, Bench Press, heaviest weight, 70 kilograms"
        var spokenText: String

        var id: String { "\(exerciseID.uuidString)-\(kind)" }
    }

    static let newRecordsHeader = "New Records"
    static let recordsAchievedHeader = "Records Achieved"

    static func title(_ kind: RecordKind) -> String {
        switch kind {
        case .heaviestWeight: "Heaviest weight"
        case .estimatedOneRepMax: "Best estimated 1RM"
        case .bestSetVolume: "Best set volume"
        case .bestSessionVolume: "Best session volume"
        }
    }

    /// The short title for tight places.
    static func shortTitle(_ kind: RecordKind) -> String {
        kind == .estimatedOneRepMax ? "Est. 1RM" : title(kind)
    }

    /// Spoken form of the kind, lowercase, for use inside a sentence.
    static func spokenTitle(_ kind: RecordKind) -> String {
        switch kind {
        case .heaviestWeight: "heaviest weight"
        case .estimatedOneRepMax: "best estimated one-rep max"
        case .bestSetVolume: "best set volume"
        case .bestSessionVolume: "best session volume"
        }
    }

    /// "86.7 kg". A record value is always > 0, so there's never "Bodyweight".
    static func valueText(_ value: Double, locale: Locale = .current) -> String {
        Formatters.volume(value, locale: locale)
    }

    static func spokenValue(_ value: Double, locale: Locale = .current) -> String {
        Formatters.spokenKilograms(value, locale: locale)
    }

    /// "Heaviest weight · 70 kg"
    static func detailText(_ kind: RecordKind, value: Double, locale: Locale = .current) -> String {
        "\(title(kind)) · \(valueText(value, locale: locale))"
    }

    /// "New record, Bench Press, heaviest weight, 70 kilograms"
    static func spokenText(
        exerciseName: String, kind: RecordKind, value: Double, locale: Locale = .current
    ) -> String {
        "New record, \(exerciseName), \(spokenTitle(kind)), \(spokenValue(value, locale: locale))"
    }

    /// The rows: for each exercise of the session in order, the kinds its performance beats among
    /// `history` (earlier sessions only), in kind order.
    static func rows(
        for performances: [ExercisePerformance], among history: [ExercisePerformance], names: [UUID: String],
        locale: Locale = .current
    ) -> [Row] {
        performances.flatMap { performance in
            let name = names[performance.exerciseID] ?? SessionMessages.fallbackExerciseName
            return RecordRules.newRecords(in: performance, among: history).map { kind in
                let value = RecordRules.value(of: kind, in: performance)
                return Row(
                    exerciseID: performance.exerciseID, kind: kind, exerciseName: name,
                    detailText: detailText(kind, value: value, locale: locale),
                    spokenText: spokenText(exerciseName: name, kind: kind, value: value, locale: locale))
            }
        }
    }
}
