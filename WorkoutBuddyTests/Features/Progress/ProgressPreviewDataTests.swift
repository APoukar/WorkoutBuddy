import Foundation
import SwiftData
import Testing
@testable import WorkoutBuddy

@MainActor
struct ProgressPreviewDataTests {
    @Test func archivedAndActiveBenchPressBothHaveProgress() throws {
        let preview = ProgressPreviewData.make()
        let context = preview.container.mainContext
        let dates = ProgressRules.lastDates(of: RecordsLibrary(context: context).performances())
        let exercises = try context.fetch(FetchDescriptor<Exercise>()).filter { dates[$0.id] != nil }
        let matches = ExerciseGrouping.grouped(exercises, matching: "bench").flatMap(\.exercises)
        #expect(matches.map(\.name) == ["Bench Press", "Bench Press"])
        #expect(matches.filter { !$0.isArchived }.map(\.id) == [preview.benchID])
        let archived = try #require(matches.first { $0.isArchived })
        let archivedDate = try #require(dates[archived.id])
        let activeDate = try #require(dates[preview.benchID])
        #expect(archivedDate < activeDate)
    }

    @Test func previewExercisesCoverChartStates() {
        let now = Date.now
        let preview = ProgressPreviewData.make(now: now)
        let library = RecordsLibrary(context: preview.container.mainContext)
        func charts(_ id: UUID, _ range: ProgressRange = .threeMonths) -> ExerciseProgressContent.Charts {
            let history = library.performances(exerciseIDs: [id])
            return ExerciseProgressContent(performances: history).charts(in: range, now: now, calendar: .current)
        }

        #expect(charts(preview.benchID, .oneMonth).points.count == 4)
        #expect(charts(preview.benchID).points.count == 12)
        #expect(charts(preview.benchID, .all).points.count == 16)
        #expect(charts(preview.singleID).points.count == 1)
        #expect(charts(preview.emptyRangeID).isEmpty)
        #expect(!charts(preview.emptyRangeID, .all).isEmpty)
        let bodyweight = charts(preview.bodyweightID)
        #expect(bodyweight.points.count == 4)
        #expect(bodyweight.points.allSatisfy { $0.maxWeight == 0 && $0.totalVolume == 0 && $0.estimatedOneRepMax == 0 })
    }
}
