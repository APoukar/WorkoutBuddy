import Foundation
import Testing
@testable import WorkoutBuddy

struct ExerciseProgressContentTests {
    private let bench = UUID()
    private let us = Locale(identifier: "en_US")
    private let utc = TimeZone(identifier: "UTC")!
    private let first = Date(timeIntervalSince1970: 1_600_000_000)  // Sep 13, 2020
    private var now: Date { first + 100 * 86_400 }
    private var cal: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = utc
        return calendar
    }

    private func performance(_ date: Date, kg: Double) -> ExercisePerformance {
        .init(exerciseID: bench, sessionID: UUID(), startedAt: date,
              sets: [.init(id: UUID(), reps: 3, kg: kg)])
    }

    @Test func pickerChangesPointsAndDomainButRecordsStayAllTime() {
        let input = [performance(now - 3600, kg: 20), performance(first, kg: 62.5)]
        let content = ExerciseProgressContent(performances: input, locale: us, timeZone: utc)
        let all = content.charts(in: .all, now: now, calendar: cal)
        #expect(all.domain == first...now)
        #expect(all.summary == "2 workouts")
        let recent = content.charts(in: .threeMonths, now: now, calendar: cal)
        #expect(recent.points.map(\.maxWeight) == [20])
        #expect(recent.summary == "1 workout")
        #expect(!recent.isEmpty)
        #expect(content.records.map(\.kind) == RecordKind.allCases)
        #expect(content.records.map { [$0.title, $0.value, $0.date].compactMap { $0 }.joined(separator: " · ") } == [
            "Heaviest weight · 62.5\u{00A0}kg · Sep 13, 2020",
            "Best estimated 1RM · 68.8\u{00A0}kg · Sep 13, 2020",
            "Best set volume · 187.5\u{00A0}kg · Sep 13, 2020",
            "Best session volume · 187.5\u{00A0}kg · Sep 13, 2020",
        ])
    }

    @Test func emptyPeriodStillHasRecords() {
        let content = ExerciseProgressContent(performances: [performance(first, kg: 60)])
        let charts = content.charts(in: .oneMonth, now: now, calendar: cal)
        #expect(charts.isEmpty)
        #expect(charts.summary == "0 workouts")
        #expect(!content.isEmpty)
        #expect(content.records.allSatisfy { $0.value?.contains("kg") == true && $0.date != nil })
    }

    @Test func emptyHistoryHasNoAllDomain() {
        let content = ExerciseProgressContent(performances: [])
        #expect(content.isEmpty)
        let charts = content.charts(in: .all, now: now, calendar: cal)
        #expect(charts.domain == nil)
        #expect(charts.isEmpty)
    }

    @Test func bodyweightHasChartsButNoRecords() {
        let content = ExerciseProgressContent(performances: [performance(first, kg: 0)])
        #expect(!content.charts(in: .all, now: now, calendar: cal).isEmpty)
        #expect(content.records.map(\.kind) == RecordKind.allCases)
        #expect(content.records.allSatisfy { $0.value == nil && $0.date == nil })
        #expect(content.records[1].spokenText == "best estimated one-rep max, No record yet")
    }

    @Test func czechRegionUsesRoundedValuesForChartsAndRecordTexts() {
        let locale = Locale(identifier: "cs_CZ")
        let content = ExerciseProgressContent(
            performances: [performance(first, kg: 13.5)], locale: locale, timeZone: utc)
        let charts = content.charts(in: .all, now: now, calendar: cal)
        #expect(charts.points.first?.estimatedOneRepMax == 14.8)
        let date = Formatters.shortDate(first, locale: locale, timeZone: utc)
        #expect(content.records[1].value == "14,8\u{00A0}kg")
        #expect(content.records[1].date == date)
        #expect(content.records[1].spokenText == "best estimated one-rep max, 14,8 kilograms, \(date)")
    }
}
