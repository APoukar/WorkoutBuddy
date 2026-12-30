import Foundation
import SwiftData
import Testing
@testable import WorkoutBuddy

@MainActor
struct ProgressPreviewDataTests {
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
