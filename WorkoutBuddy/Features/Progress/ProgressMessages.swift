import Foundation

nonisolated enum ProgressMessages {
    static let maxWeight = "Max weight"
    static let totalVolume = "Total volume"
    static let estimatedOneRepMax = "Estimated 1RM"
    static let spokenEstimatedOneRepMax = "Estimated one-rep max"
    static let emptyPeriod = "No workouts in this period"
    static let recordsHeader = "Records"
    static let noRecord = "No record yet"

    static func workouts(_ count: Int) -> String {
        count == 1 ? "1 workout" : "\(count) workouts"
    }

    /// The Records section always has one row per kind, even before a weighted set is done.
    static func recordRow(
        _ kind: RecordKind, best: RecordBest?, locale: Locale, timeZone: TimeZone
    ) -> ExerciseProgressContent.RecordRow {
        guard let best else {
            return .init(
                kind: kind, text: "\(RecordMessages.title(kind)) · \(noRecord)",
                spokenText: "\(RecordMessages.spokenTitle(kind)), \(noRecord)")
        }
        let date = Formatters.shortDate(best.date, locale: locale, timeZone: timeZone)
        let detail = RecordMessages.detailText(kind, value: best.value, locale: locale)
        let spoken = RecordMessages.spokenValue(best.value, locale: locale)
        return .init(
            kind: kind, text: "\(detail) · \(date)",
            spokenText: "\(RecordMessages.spokenTitle(kind)), \(spoken), \(date)")
    }
}
