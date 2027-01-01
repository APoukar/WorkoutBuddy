import Foundation

/// Built once per history change for one exercise. Only the charts follow the range picker.
nonisolated struct ExerciseProgressContent: Sendable {
    struct RecordRow: Identifiable, Equatable, Sendable {
        let kind: RecordKind
        let value: String?
        let date: String?
        var title: String { RecordMessages.title(kind) }
        let spokenText: String

        var id: RecordKind { kind }
    }

    struct Charts: Sendable {
        let points: [ProgressPoint]
        let domain: ClosedRange<Date>?

        var isEmpty: Bool { points.isEmpty }
        var summary: String { ProgressMessages.workouts(points.count) }
    }

    private let points: [ProgressPoint]
    let records: [RecordRow]
    var isEmpty: Bool { points.isEmpty }

    /// Pass the performances from RecordsLibrary filtered to this exercise.
    init(performances: [ExercisePerformance], locale: Locale = .current, timeZone: TimeZone = .current) {
        points = ProgressRules.points(of: performances)
        let bests = RecordRules.bests(of: performances)
        records = RecordKind.allCases.map {
            ProgressMessages.recordRow($0, best: bests[$0], locale: locale, timeZone: timeZone)
        }
    }

    func charts(in range: ProgressRange, now: Date, calendar: Calendar) -> Charts {
        guard let domain = ProgressRules.domain(for: range, points: points, now: now, calendar: calendar) else {
            return Charts(points: [], domain: nil)
        }
        return Charts(points: points.filter { domain.contains($0.date) }, domain: domain)
    }
}
