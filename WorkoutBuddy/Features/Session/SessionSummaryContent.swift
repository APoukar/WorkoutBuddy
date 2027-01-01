import Foundation

/// The texts of the workout summary, built from the stats. Pure, so it can be unit tested.
/// The summary view gets only this value, never a model.
nonisolated struct SessionSummaryContent: Equatable, Sendable {
    var title: String
    var durationText: String
    var spokenDurationText: String
    let doneCount: Int
    let skippedCount: Int
    let notPerformedCount: Int
    var showsTrophy: Bool { canSave && notPerformedCount == 0 }
    var volumeText: String
    var spokenVolumeText: String
    /// Whether Save is offered. Without a done set the summary offers Discard instead.
    var canSave: Bool
    /// The new personal records, in exercise then kind order. Empty when the summary can't be saved.
    var records: [RecordMessages.Row] = []

    /// `snapshot` is the live session the stats come from. `sessionID` and `history` (the finished sessions'
    /// performances) give the records: only performances earlier than the session count. `names` are looked
    /// up by exercise ID.
    init(
        _ stats: SessionStats, snapshot: SessionSnapshot? = nil, sessionID: UUID? = nil,
        history: [ExercisePerformance] = [], names: [UUID: String] = [:], locale: Locale = .current
    ) {
        // A workout that can't be saved (no done set) wasn't completed either.
        title = SessionMessages.summaryTitle(endedEarly: stats.endedEarly || !stats.canSave)
        durationText = SessionMessages.durationText(stats, locale: locale)
        spokenDurationText = SessionMessages.spokenDurationText(stats, locale: locale)
        doneCount = stats.doneCount
        skippedCount = stats.skippedCount
        notPerformedCount = stats.notPerformedCount
        volumeText = SessionMessages.volumeText(stats, locale: locale)
        spokenVolumeText = SessionMessages.spokenVolumeText(stats, locale: locale)
        canSave = stats.canSave
        if stats.canSave, let snapshot, let sessionID {
            records = RecordMessages.rows(
                for: ExercisePerformance.performances(of: snapshot, sessionID: sessionID), among: history,
                names: names, locale: locale)
        }
    }
}
