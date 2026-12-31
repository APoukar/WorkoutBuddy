import Foundation
import OSLog
import SwiftData

/// Workout session operations. Every action is saved immediately (so a killed app can resume) and a
/// failed save is rolled back and rethrown. The decisions come from `SessionSnapshot`; this type
/// builds a snapshot from the models, decides, and writes back.
///
/// Every action first clears an expired rest, and does nothing (without throwing) when it doesn't apply
/// in the current state. Nothing applies to a finished session. The set actions (Done, Skip Set, Skip Rest,
/// Undo) also do nothing while paused, while a rest is running (Done, Skip Set), or when the set ID they were
/// given isn't the set they act on right now (a stale screen or a double tap). `finishRest` is not blocked
/// by a pause: it still clears a rest that expired before the pause.
///
/// After every successful save (and never after a rollback) it tells `effects` the new `SessionEffectsState`.
@MainActor
struct SessionLibrary {
    let context: ModelContext
    let effects: any SessionEffects

    init(context: ModelContext, effects: any SessionEffects = SessionEffectsProvider.current) {
        self.context = context
        self.effects = effects
    }

    // MARK: Queries

    /// The session with status `inProgress` (running, or finished and waiting for Save).
    /// If there are several (only possible through a bug), the newest `startedAt` wins and it's logged.
    func activeSession() throws -> WorkoutSession? {
        let inProgress = SessionStatus.inProgress.rawValue
        let descriptor = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { $0.statusRaw == inProgress },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        let sessions = try context.fetch(descriptor)
        if sessions.count > 1 {
            Logger(subsystem: ErrorLogging.subsystem, category: "session")
                .error("More than one session in progress: \(sessions.count, privacy: .public)")
        }
        return sessions.first
    }

    /// A value copy of the session, sets in session order (exercise by exercise, set by set).
    func snapshot(of session: WorkoutSession) -> SessionSnapshot {
        let exercises = session.orderedExercises
        var entries: [SessionSnapshot.Entry] = []
        for (exerciseIndex, exercise) in exercises.enumerated() {
            for (setIndex, set) in exercise.orderedSets.enumerated() {
                entries.append(
                    SessionSnapshot.Entry(
                        id: set.id,
                        exerciseIndex: exerciseIndex,
                        setIndex: setIndex,
                        exerciseID: exercise.exercise?.id,
                        planned: SetValues(reps: set.plannedReps, kg: set.plannedKg, restSeconds: set.plannedRestSeconds),
                        actualReps: set.actualReps,
                        actualKg: set.actualKg,
                        status: set.status,
                        completedAt: set.completedAt))
            }
        }
        return SessionSnapshot(
            startedAt: session.startedAt,
            endedAt: session.endedAt,
            pausedDuration: session.pausedDuration,
            pausedAt: session.pausedAt,
            restEndsAt: session.restEndsAt,
            lastActionAt: session.lastActionAt,
            status: session.status,
            exerciseCount: exercises.count,
            entries: entries)
    }

    /// Exercise names by ID, looked up through the references (names are never copied into a session).
    func exerciseNames(of session: WorkoutSession) -> [UUID: String] {
        let pairs = session.orderedExercises.compactMap { row in row.exercise.map { ($0.id, $0.name) } }
        return Dictionary(pairs, uniquingKeysWith: { first, _ in first })
    }

    /// What the side effects should match: the session the cover shows (`.none` when there is none, also
    /// right after Save or Discard), with names looked up through the references now.
    func effectsState() throws -> SessionEffectsState {
        guard let session = try activeSession() else { return .none }
        return .active(
            sessionID: session.id, snapshot: snapshot(of: session), workoutName: session.workout?.name,
            exerciseNames: exerciseNames(of: session))
    }

    // MARK: Start

    /// Starts a session of the template, copying its planned numbers (names are never copied).
    /// Refuses before changing anything when a session is already in progress, or the template is
    /// soft-deleted or can't start. Rows without an exercise are skipped; the rest is renumbered from 0.
    @discardableResult
    func start(_ workout: Workout, now: Date = .now) throws -> WorkoutSession {
        if try activeSession() != nil { throw SessionError.alreadyActive }
        guard !workout.isSoftDeleted, WorkoutLibrary(context: context).canStart(workout) else {
            throw SessionError.cannotStart
        }

        do {
            let session = WorkoutSession(workout: nil, startedAt: now, lastActionAt: now)
            context.insert(session)
            session.workout = workout

            let rows = workout.orderedExercises.filter { $0.exercise != nil }
            for (index, row) in rows.enumerated() {
                let sessionExercise = SessionExercise(order: index, exercise: nil)
                context.insert(sessionExercise)
                sessionExercise.session = session
                sessionExercise.exercise = row.exercise

                for (setIndex, planned) in row.orderedSets.enumerated() {
                    let set = SessionSet(
                        order: setIndex, plannedReps: planned.reps, plannedKg: planned.kg,
                        plannedRestSeconds: planned.restSeconds)
                    context.insert(set)
                    set.sessionExercise = sessionExercise
                }
            }

            try context.save()
            reportToEffects()
            return session
        } catch {
            context.rollback()
            throw error
        }
    }

    // MARK: Set actions

    /// Done: saves the shown reps and kg (clamped and snapped) as the actual values. Then the workout
    /// finishes if no set is left, a rest starts if the set has one, else the next set opens right away.
    func completeSet(in session: WorkoutSession, setID: UUID, reps: Int, kg: Double, now: Date = .now) throws {
        try perform(session, now: now) { snapshot in
            guard let set = currentSet(of: session, setID: setID, in: snapshot, now: now) else { return }
            set.actualReps = AppSettings.clampReps(reps)
            set.actualKg = AppSettings.snapKg(kg)
            set.status = .done
            set.completedAt = now
            if self.snapshot(of: session).currentSetIndex == nil {
                finish(session, now: now)
            } else if set.plannedRestSeconds > 0 {
                session.restEndsAt = now.addingTimeInterval(TimeInterval(set.plannedRestSeconds))
            }
        }
    }

    /// Skip Set: marks the set skipped (clearing actual values an Undo may have left) and stamps
    /// `completedAt`. Never starts a rest. Finishes the workout if it was the last set.
    func skipSet(in session: WorkoutSession, setID: UUID, now: Date = .now) throws {
        try perform(session, now: now) { snapshot in
            guard let set = currentSet(of: session, setID: setID, in: snapshot, now: now) else { return }
            set.status = .skipped
            set.actualReps = nil
            set.actualKg = nil
            set.completedAt = now
            if self.snapshot(of: session).currentSetIndex == nil {
                finish(session, now: now)
            }
        }
    }

    /// Skip Rest: ends a running rest, so the next set opens.
    func skipRest(in session: WorkoutSession, now: Date = .now) throws {
        try perform(session, now: now) { snapshot in
            guard !snapshot.isPaused else { return }
            session.restEndsAt = nil
        }
    }

    /// Undo: turns the set whose rest is running back to pending, keeping its actual values
    /// (the set screen opens with them) and clearing `completedAt` and the rest.
    func undo(in session: WorkoutSession, setID: UUID, now: Date = .now) throws {
        try perform(session, now: now) { snapshot in
            guard !snapshot.isPaused, let index = snapshot.undoTargetIndex(now: now),
                snapshot.entries[index].id == setID, let set = modelSet(id: setID, in: session)
            else { return }
            set.status = .pending
            set.completedAt = nil
            session.restEndsAt = nil
        }
    }

    /// The foreground auto-advance when the rest countdown reaches 0: clears an expired rest.
    /// Does nothing while the rest is still running.
    func finishRest(in session: WorkoutSession, now: Date = .now) throws {
        try perform(session, now: now) { _ in }
    }

    // MARK: Review edits

    /// Corrects the reps and kg of a done set (clamped and snapped). Does nothing, without saving or
    /// stamping, when the values equal the stored ones. Works on a running session and on one waiting for
    /// Save; never touches rests, pauses or `completedAt`.
    func editDoneSet(in session: WorkoutSession, setID: UUID, reps: Int, kg: Double, now: Date = .now) throws {
        guard session.status == .inProgress, let set = modelSet(id: setID, in: session), set.status == .done else { return }
        let newReps = AppSettings.clampReps(reps)
        let newKg = AppSettings.snapKg(kg)
        guard set.actualReps != newReps || set.actualKg != newKg else { return }
        try commit {
            set.actualReps = newReps
            set.actualKg = newKg
            stampReview(session, now: now)
        }
    }

    /// Marks a skipped set as done with the given reps and kg (clamped and snapped); keeps the skip's `completedAt`.
    func markSkippedAsDone(in session: WorkoutSession, setID: UUID, reps: Int, kg: Double, now: Date = .now) throws {
        guard session.status == .inProgress, let set = modelSet(id: setID, in: session), set.status == .skipped else { return }
        try commit {
            set.status = .done
            set.actualReps = AppSettings.clampReps(reps)
            set.actualKg = AppSettings.snapKg(kg)
            stampReview(session, now: now)
        }
    }

    /// Marks a done set as skipped: its actual values are cleared (skipped sets have none); keeps `completedAt`.
    func markDoneAsSkipped(in session: WorkoutSession, setID: UUID, now: Date = .now) throws {
        guard session.status == .inProgress, let set = modelSet(id: setID, in: session), set.status == .done else { return }
        try commit {
            set.status = .skipped
            set.actualReps = nil
            set.actualKg = nil
            stampReview(session, now: now)
        }
    }

    // MARK: Pause, end, discard, save

    /// Pause: freezes the elapsed time and any running rest until Resume. Does nothing when already paused.
    func pause(in session: WorkoutSession, now: Date = .now) throws {
        try perform(session, now: now) { snapshot in
            guard !snapshot.isPaused else { return }
            session.pausedAt = now
        }
    }

    /// Resume: adds the pause to `pausedDuration` and moves a still-running rest later by the same amount.
    /// Does nothing when not paused. A rest that expired before the pause was already cleared, so it can't come back.
    func resume(in session: WorkoutSession, now: Date = .now) throws {
        try perform(session, now: now) { snapshot in
            guard snapshot.isPaused, let pausedAt = session.pausedAt else { return }
            let pause = max(0, now.timeIntervalSince(pausedAt))
            session.pausedDuration += pause
            if let restEndsAt = session.restEndsAt {
                session.restEndsAt = restEndsAt.addingTimeInterval(pause)
            }
            session.pausedAt = nil
        }
    }

    /// End Workout: finishes the workout, which then shows the summary. The remaining sets stay pending
    /// (with any actual values an Undo left) until Save marks them not performed, so Back to Workout can
    /// continue them. Does nothing when no set is done: such a workout can only be discarded.
    func endEarly(in session: WorkoutSession, now: Date = .now) throws {
        try perform(session, now: now) { snapshot in
            guard snapshot.hasDoneSet else { return }
            finish(session, now: now)
        }
    }

    /// Back to Workout, from the summary of a finished, unsaved workout: continues the workout on the set
    /// screen, not paused. The time spent on the summary doesn't count (it's added to `pausedDuration`).
    /// If the workout ended by Done or Skip on the last set, that set goes back to pending, keeping its
    /// actual values and clearing `completedAt`, like Undo. A rest that was running isn't restored.
    /// Does nothing on a running or saved session.
    ///
    /// Bad data only: a session whose sets are all resolved but that has no `endedAt` (the summary shows
    /// there too) counts as ended at its last activity, like in `save`.
    func backToWorkout(in session: WorkoutSession, now: Date = .now) throws {
        guard session.status == .inProgress else { return }
        let before = snapshot(of: session)
        guard before.endedAt != nil || before.currentSetIndex == nil else { return }
        try commit {
            if before.endedAt == nil { finish(session, now: before.lastActivity) }
            let endedAt = session.endedAt ?? before.lastActivity
            session.pausedDuration += max(0, now.timeIntervalSince(endedAt))
            session.endedAt = nil
            session.lastActionAt = now
            if snapshot(of: session).currentSetIndex == nil,
                let last = session.orderedExercises.flatMap(\.orderedSets).last(where: { $0.status == .done || $0.status == .skipped })
            {
                last.status = .pending
                last.completedAt = nil
            }
        }
    }

    /// Deletes a session that is still in progress (running, or finished and waiting for Save); the
    /// cascade removes its exercises and sets. Does nothing on a saved session: deleting one from
    /// History is a separate operation (records are derived from history, so deleting needs no recalculation).
    func discard(_ session: WorkoutSession) throws {
        guard session.status == .inProgress else { return }
        try commit { context.delete(session) }
    }

    /// Save: marks the sets still pending as not performed and finalizes a finished session that has a done
    /// set. Does nothing without a done set, on a session that is still running, or on one that is already saved.
    ///
    /// Bad data only: a session whose sets are all resolved but that has no `endedAt` is ended at its
    /// last activity first, so the user is never stuck on a summary whose Save does nothing.
    func save(_ session: WorkoutSession) throws {
        guard session.status == .inProgress else { return }
        let before = snapshot(of: session)
        guard before.hasDoneSet else { return }
        if before.endedAt == nil, before.currentSetIndex != nil { return }
        try commit {
            if before.endedAt == nil { finish(session, now: before.lastActivity) }
            finalize(session)
        }
    }

    /// End Workout, for recovery after a kill: finishes the workout at its last recorded activity (not the
    /// launch time), so the summary opens and Save stores it. Nothing is marked or saved to history yet.
    /// Does nothing without a done set, or on a session that is already finished or saved.
    func endForRecovery(_ session: WorkoutSession) throws {
        guard session.status == .inProgress, session.endedAt == nil else { return }
        let before = snapshot(of: session)
        guard before.hasDoneSet else { return }
        try commit { finish(session, now: before.lastActivity) }
    }

    // MARK: Helpers

    /// Runs one action: does nothing on a finished session; otherwise stamps `lastActionAt`, clears an
    /// expired rest, runs `body` with a snapshot taken after that, and saves once. A failed save is
    /// rolled back and rethrown.
    private func perform(_ session: WorkoutSession, now: Date, _ body: (SessionSnapshot) -> Void) throws {
        guard session.endedAt == nil else { return }
        try commit {
            session.lastActionAt = now
            let before = snapshot(of: session)
            if before.hasExpiredRest(now: now) {
                session.restEndsAt = nil
            }
            body(snapshot(of: session))
        }
    }

    /// The model of the current (first pending) set, if the set actions apply right now and `setID` is
    /// that set: not paused and no rest running.
    private func currentSet(of session: WorkoutSession, setID: UUID, in snapshot: SessionSnapshot, now: Date)
        -> SessionSet?
    {
        guard !snapshot.isPaused, snapshot.restRemaining(now: now) == nil,
            let index = snapshot.currentSetIndex, snapshot.entries[index].id == setID
        else { return nil }
        return modelSet(id: setID, in: session)
    }

    /// Marks the sets still pending as not performed, then sets the final status: ended early if any set
    /// was left not performed, else completed. Saved sessions never have pending sets.
    /// Personal records are derived from history when shown, so nothing is needed here.
    private func finalize(_ session: WorkoutSession) {
        markPendingNotPerformed(session)
        let snapshot = snapshot(of: session)
        let stats = SessionStats(snapshot, now: snapshot.endedAt ?? .now)
        session.status = stats.endedEarly ? .endedEarly : .completed
    }

    private func markPendingNotPerformed(_ session: WorkoutSession) {
        for set in session.orderedExercises.flatMap(\.orderedSets) where set.status == .pending {
            set.status = .notPerformed
            set.actualReps = nil
            set.actualKg = nil
            set.completedAt = nil
        }
    }

    /// A review edit counts as activity only while the workout runs; a finished one keeps its `endedAt` and duration.
    private func stampReview(_ session: WorkoutSession, now: Date) {
        if session.endedAt == nil { session.lastActionAt = now }
    }

    /// Runs `body` and saves once; a failed save is rolled back and rethrown. After a successful save the
    /// effects are told the new state.
    private func commit(_ body: () -> Void) throws {
        body()
        do { try context.save() } catch { context.rollback(); throw error }
        reportToEffects()
    }

    /// Tells the effects the stored state after a save. The action has already succeeded, so if the state
    /// can't be read the error is only logged and the report is skipped.
    private func reportToEffects() {
        let state: SessionEffectsState
        do {
            state = try effectsState()
        } catch {
            ErrorLogging.log(error, action: "Read session state for effects", category: "session")
            return
        }
        effects.sessionChanged(state)
    }

    private func modelSet(id: UUID, in session: WorkoutSession) -> SessionSet? {
        session.orderedExercises.flatMap(\.orderedSets).first { $0.id == id }
    }

    /// Ends the workout at `now`. Always clears the transient state, after folding a running pause
    /// into `pausedDuration`.
    private func finish(_ session: WorkoutSession, now: Date) {
        if let pausedAt = session.pausedAt {
            session.pausedDuration += max(0, now.timeIntervalSince(pausedAt))
        }
        session.endedAt = now
        session.pausedAt = nil
        session.restEndsAt = nil
    }
}
