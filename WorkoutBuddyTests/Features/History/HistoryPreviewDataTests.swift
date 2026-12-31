import Foundation
import SwiftData
import Testing

@testable import WorkoutBuddy

@MainActor
struct HistoryPreviewDataTests {
    @Test func buildsFinishedSessionsInOrder() throws {
        let preview = HistoryPreviewData.make()
        let library = HistoryLibrary(context: preview.container.mainContext)
        let finished = try library.finishedSessions()
        #expect(finished.map(\.id) == preview.sessionIDs)
        #expect(library.session(id: preview.endedEarlyID)?.status == .endedEarly)
        #expect(library.session(id: preview.completedID)?.status == .completed)
        // Two sessions yesterday, one on each other day.
        let calendar = Calendar.current
        let days = finished.map { calendar.startOfDay(for: $0.startedAt) }
        #expect(finished.count == 6)
        #expect(Set(days).count == 5)
        let history = RecordsLibrary(context: preview.container.mainContext).performances()
        let badges = RecordRules.badges(for: preview.recordsID, in: history)
        #expect(badges.setKinds.values.first == [.heaviestWeight, .estimatedOneRepMax, .bestSetVolume])
        #expect(badges.sessionVolumeExerciseIDs.count == 1)
    }

    @Test func deletedTemplateAndArchivedExerciseStillShowNames() throws {
        let preview = HistoryPreviewData.make()
        let context = preview.container.mainContext
        let library = HistoryLibrary(context: context)
        let bodyweight = try #require(library.session(id: preview.bodyweightID))
        #expect(bodyweight.workout?.isSoftDeleted == true)
        let endedEarly = try #require(library.session(id: preview.endedEarlyID))
        let sessions = SessionLibrary(context: context)
        let content = SessionDetailContent(
            sessions.snapshot(of: endedEarly), workoutName: endedEarly.workout?.name,
            exerciseNames: sessions.exerciseNames(of: endedEarly), locale: Locale(identifier: "en_US"))
        #expect(content.workoutName == "Legs")
        #expect(content.endedEarlyText == "Ended early")
        #expect(content.sections.map(\.name) == ["Back Squat", "Leg Press"])
        let statuses = content.sections.flatMap(\.rows).map(\.status)
        #expect(statuses == [.done, .done, .skipped, .notPerformed])
        #expect(content.sections[0].rows[1].plannedText != nil)
    }
}
