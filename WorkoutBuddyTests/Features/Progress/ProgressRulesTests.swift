import Foundation
import Testing
@testable import WorkoutBuddy

struct ProgressRulesTests {
    private let bench = UUID()
    private let cal: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
        cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func performance(_ date: Date, exercise: UUID? = nil, kg: Double = 60) -> ExercisePerformance {
        .init(exerciseID: exercise ?? bench, sessionID: UUID(), startedAt: date,
              sets: [.init(id: UUID(), reps: 10, kg: kg)])
    }

    @Test func lastDatePerExerciseIncludesBodyweight() {
        let other = UUID()
        let early = date(2026, 11, 1)
        let late = date(2026, 11, 14)
        let input = [performance(late), performance(early, exercise: other, kg: 0), performance(early)]
        #expect(ProgressRules.lastDates(of: input) == [bench: late, other: early])
        #expect(ProgressRules.lastDates(of: []).isEmpty)
    }

    @Test func onePointPerSessionWithIndependentBestsAndTotal() {
        var first = performance(date(2026, 11, 14, 8))
        first.sets.append(.init(id: UUID(), reps: 1, kg: 70))
        let second = performance(date(2026, 11, 14, 18), kg: 0)
        let points = ProgressRules.points(of: [second, first])
        #expect(points == [
            ProgressPoint(id: first.sessionID, date: first.startedAt, maxWeight: 70,
                          totalVolume: 670, estimatedOneRepMax: 80),
            ProgressPoint(id: second.sessionID, date: second.startedAt, maxWeight: 0,
                          totalVolume: 0, estimatedOneRepMax: 0),
        ])
    }

    @Test func equalStartsKeepBothSessionsInRecordOrder() {
        let a = performance(date(2026, 11, 14))
        let b = performance(a.startedAt)
        let ids = [a.sessionID, b.sessionID].sorted { $0.uuidString < $1.uuidString }
        #expect(ProgressRules.points(of: [a, b]).map(\.id) == ids)
        #expect(ProgressRules.points(of: [b, a]).map(\.id) == ids)
    }

    @Test func rangesStartAtMidnightAndClampToLastDayOfMonth() {
        let now = date(2026, 5, 31, 16)
        #expect(ProgressRange.oneMonth.start(now: now, calendar: cal) == date(2026, 4, 30))
        #expect(ProgressRange.threeMonths.start(now: now, calendar: cal) == date(2026, 2, 28))
        #expect(ProgressRange.sixMonths.start(now: now, calendar: cal) == date(2025, 11, 30))
        #expect(ProgressRange.oneYear.start(now: now, calendar: cal) == date(2025, 5, 31))
        #expect(ProgressRange.all.start(now: now, calendar: cal) == nil)
        #expect(ProgressRange.oneMonth.start(now: date(2024, 3, 31), calendar: cal) == date(2024, 2, 29))
    }

    @Test func localMidnightOnBothDSTTransitions() {
        let spring = ProgressRange.oneMonth.start(now: date(2026, 4, 29, 18), calendar: cal)
        let fall = ProgressRange.oneMonth.start(now: date(2026, 11, 25, 18), calendar: cal)
        #expect(spring == date(2026, 3, 29))
        #expect(fall == date(2026, 10, 25))
    }

    @Test func wholeFirstDayAndNowAreIncluded() {
        let start = date(2026, 3, 29)
        let late = date(2026, 3, 29, 23)
        let now = date(2026, 4, 29, 8)
        let input = [start - 1, start, late, now, now + 1].map { performance($0) }
        let charts = ExerciseProgressContent(performances: input).charts(in: .oneMonth, now: now, calendar: cal)
        #expect(charts.domain == start...now)
        #expect(charts.points.map(\.date) == [start, late, now])
        #expect(charts.summary == "3 workouts")
    }
}
