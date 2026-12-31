import Foundation

nonisolated enum ProgressRange: String, CaseIterable, Sendable {
    case oneMonth = "1M"
    case threeMonths = "3M"
    case sixMonths = "6M"
    case oneYear = "1Y"
    case all = "All"

    /// All has no cutoff. A month range includes the whole first local day.
    func start(now: Date, calendar: Calendar) -> Date? {
        let months: Int
        switch self {
        case .oneMonth: months = 1
        case .threeMonths: months = 3
        case .sixMonths: months = 6
        case .oneYear: months = 12
        case .all: return nil
        }
        guard let date = calendar.date(byAdding: .month, value: -months, to: now) else { return nil }
        return calendar.startOfDay(for: date)
    }
}

/// One session supplies a point on each chart, including zeroes for Bodyweight.
nonisolated struct ProgressPoint: Identifiable, Equatable, Sendable {
    let id: UUID
    let date: Date
    let maxWeight: Double
    let totalVolume: Double
    let estimatedOneRepMax: Double
}

nonisolated enum ProgressRules {
    /// The keys are exactly the exercises to list, including archived ones.
    static func lastDates(of performances: [ExercisePerformance]) -> [UUID: Date] {
        Dictionary(performances.map { ($0.exerciseID, $0.startedAt) }, uniquingKeysWith: max)
    }

    /// All performances of one exercise, in any order.
    static func points(of performances: [ExercisePerformance]) -> [ProgressPoint] {
        performances.sorted(by: { RecordRules.isEarlier($0, than: $1) }).map {
            ProgressPoint(
                id: $0.sessionID, date: $0.startedAt,
                maxWeight: RecordRules.value(of: .heaviestWeight, in: $0),
                totalVolume: RecordRules.value(of: .bestSessionVolume, in: $0),
                estimatedOneRepMax: RecordRules.value(of: .estimatedOneRepMax, in: $0))
        }
    }

    /// The same closed interval filters the points and sets the charts' x axis.
    static func domain(
        for range: ProgressRange, points: [ProgressPoint], now: Date, calendar: Calendar
    ) -> ClosedRange<Date>? {
        guard let start = range.start(now: now, calendar: calendar) ?? points.map(\.date).min(),
              start <= now else { return nil }
        return start...now
    }
}
