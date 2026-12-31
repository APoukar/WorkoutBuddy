import Foundation

/// Everything the session detail shows, as plain values built from a snapshot and the looked-up names.
/// The view keeps this value, never a model, so a deleted session can't be read. Pure, so it can be unit tested.
nonisolated struct SessionDetailContent: Equatable, Sendable {
    /// One set row: "Set 2", "8 × 60 kg", and the plan underneath where it differs.
    struct SetRow: Equatable, Sendable, Identifiable {
        /// The set's ID.
        var id: UUID
        var title: String
        var primaryText: String
        /// "Planned 10 × 60 kg": for a changed, skipped or not-performed set. `nil` for a set done as planned.
        var plannedText: String?
        /// The whole row as one VoiceOver element.
        var spokenText: String
        var status: SetStatus
        var recordKinds: [RecordKind] = []
    }

    struct VolumeRecord: Equatable, Sendable {
        var text: String
        var spokenText: String
    }

    /// One exercise of the session.
    struct Section: Equatable, Sendable, Identifiable {
        /// The position of the exercise in the session. Not the exercise ID, which can be `nil` for several.
        var id: Int
        /// `nil` when the reference is gone.
        var exerciseID: UUID?
        var name: String
        var rows: [SetRow]
        var volumeRecord: VolumeRecord?
        /// A skipped exercise can still have progress from another finished workout.
        var progressExerciseID: UUID?
    }

    var workoutName: String
    var startedAt: Date
    var startText: String
    /// "Ended early" for an ended-early session, otherwise `nil`.
    var endedEarlyText: String?
    var durationText: String
    var spokenDurationText: String
    var volumeText: String
    var spokenVolumeText: String
    var records: [RecordMessages.Row]
    var sections: [Section]

    /// - Parameters:
    ///   - workoutName: from the template reference (soft-deleted or not); `nil` when it's gone.
    ///   - exerciseNames: `SessionLibrary.exerciseNames(of:)`, by exercise ID.
    ///   - history: finished performances including this session, limited to its exercises.
    init(
        _ snapshot: SessionSnapshot, workoutName: String?, exerciseNames: [UUID: String],
        sessionID: UUID? = nil, history: [ExercisePerformance] = [],
        locale: Locale = .current, timeZone: TimeZone = .current
    ) {
        let stats = SessionStats(snapshot, now: snapshot.endedAt ?? snapshot.startedAt)
        self.workoutName = HistoryMessages.workoutName(workoutName)
        startedAt = snapshot.startedAt
        startText = Formatters.sessionStart(snapshot.startedAt, locale: locale, timeZone: timeZone)
        endedEarlyText = snapshot.status == .endedEarly ? HistoryMessages.endedEarlyText : nil
        durationText = SessionMessages.durationText(stats, locale: locale)
        spokenDurationText = SessionMessages.spokenDurationText(stats, locale: locale)
        volumeText = SessionMessages.volumeText(stats, locale: locale)
        spokenVolumeText = SessionMessages.spokenVolumeText(stats, locale: locale)

        let performances = history.filter { $0.sessionID == sessionID }
        records = RecordMessages.rows(for: performances, among: history, names: exerciseNames, locale: locale)
        let badges = sessionID.map { RecordRules.badges(for: $0, in: history) } ?? RecordBadges()
        var volumes: [UUID: VolumeRecord] = [:]
        for performance in performances where badges.sessionVolumeExerciseIDs.contains(performance.exerciseID) {
            let value = RecordRules.value(of: .bestSessionVolume, in: performance)
            volumes[performance.exerciseID] = VolumeRecord(
                text: "Session volume record · \(RecordMessages.valueText(value, locale: locale))",
                spokenText: "Session volume record, \(RecordMessages.spokenValue(value, locale: locale))")
        }

        let progressIDs = Set(history.map(\.exerciseID))
        var sections: [Section] = []
        for entry in snapshot.entries {
            if sections.last?.id != entry.exerciseIndex {
                let name = entry.exerciseID.flatMap { exerciseNames[$0] } ?? SessionMessages.fallbackExerciseName
                sections.append(Section(
                    id: entry.exerciseIndex, exerciseID: entry.exerciseID, name: name, rows: [],
                    volumeRecord: entry.exerciseID.flatMap { volumes[$0] },
                    progressExerciseID: entry.exerciseID.flatMap { progressIDs.contains($0) ? $0 : nil }))
            }
            var row = Self.row(for: entry, locale: locale)
            if let kinds = badges.setKinds[entry.id] {
                row.recordKinds = kinds
                row.spokenText += ", personal record: " + kinds.map(RecordMessages.spokenTitle).joined(separator: ", ")
            }
            sections[sections.count - 1].rows.append(row)
        }
        self.sections = sections
    }

    private static func row(for entry: SessionSnapshot.Entry, locale: Locale) -> SetRow {
        let title = ExerciseSetsRules.sectionTitle(forSetAt: entry.setIndex)
        let planned = entry.planned
        let plannedText = HistoryMessages.plannedText(planned, locale: locale)
        let spokenPlanned = HistoryMessages.spokenPlannedText(planned, locale: locale)

        switch entry.status {
        case .done:
            // A done set always has actual values; the plan is only a defensive fallback.
            let actual = SetValues(
                reps: entry.actualReps ?? planned.reps, kg: entry.actualKg ?? planned.kg, restSeconds: planned.restSeconds)
            let differs = actual.reps != planned.reps || actual.kg != planned.kg
            return SetRow(
                id: entry.id, title: title,
                primaryText: SetSummary.line(actual, locale: locale),
                plannedText: differs ? plannedText : nil,
                spokenText: "\(title), \(SetSummary.spokenLine(actual, locale: locale))"
                    + (differs ? ", \(spokenPlanned)" : ""),
                status: entry.status)
        case .skipped:
            return SetRow(
                id: entry.id, title: title, primaryText: HistoryMessages.skippedText, plannedText: plannedText,
                spokenText: "\(title), skipped, \(spokenPlanned)", status: entry.status)
        case .notPerformed, .pending:
            // A saved session has no pending sets; if one slips through it reads as not performed.
            return SetRow(
                id: entry.id, title: title, primaryText: HistoryMessages.notPerformedText, plannedText: plannedText,
                spokenText: "\(title), not performed, \(spokenPlanned)", status: entry.status)
        }
    }
}
