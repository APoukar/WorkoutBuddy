import SwiftUI

/// The workout summary (F5): title, workout name, duration, set counts, total volume and the pinned
/// Save button. Without a done set it offers Discard Workout instead, with a note. Back to Workout goes
/// under either one. Takes plain values and callbacks only; Discard only reports the tap, and the owner
/// decides what to ask and keeps the state. The confirmation dialog is anchored to the Discard Workout
/// button. When finished sets can be looked at, a Review Sets row (and a swipe right) opens the review.
struct SessionSummaryView: View {
    let workoutName: String
    let content: SessionSummaryContent
    let onSave: () -> Void
    let onDiscard: () -> Void
    let onBackToWorkout: () -> Void
    /// The question being asked, owned by the caller.
    @Binding var confirmation: SessionConfirmation?
    let onConfirm: (SessionConfirmation) -> Void
    /// Opens the review of the newest finished set. `nil` when there's nothing to look at.
    var onReview: (() -> Void)?

    private var navigation: ReviewNavigation {
        ReviewNavigation(
            previous: onReview.map { ReviewNavigation.Action(title: SessionMessages.reviewSetsButton, perform: $0) })
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        List {
            Section {
                heading
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }
            Section {
                statistics
                    .listRowBackground(ElectricLime.card)
            }
            SessionRecordsSection(title: RecordMessages.newRecordsHeader, records: content.records)
            if let onReview {
                Section {
                    Button(action: onReview) {
                        HStack {
                            Text(SessionMessages.reviewSetsButton)
                            Spacer()
                            Image(systemName: "chevron.forward")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(ElectricLime.secondaryText)
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .foregroundStyle(.white)
                    .listRowBackground(Color.clear)
                }
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(16)
        .contentMargins(.top, 16, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .reviewSwipes(navigation)
        .accessibilityHiddenWhenCovered()
        .bottomActionBar { actions }
        .background(ElectricLime.background.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .environment(\.usesLimeControls, true)
    }

    private var heading: some View {
        VStack(spacing: 10) {
            Text(workoutName)
                .font(.title3.bold())
                .reviewAccessibilityActions(navigation)
            Text(content.title.uppercased())
                .font(ElectricLime.heading)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .accessibilityLabel(content.title)
                .accessibilityAddTraits(.isHeader)
            if content.showsTrophy {
                HStack(spacing: 20) {
                    Image(systemName: "sparkles")
                    Image(systemName: "trophy").font(.system(size: 60))
                    Image(systemName: "sparkles")
                }
                .font(.system(size: 22))
                .foregroundStyle(ElectricLime.accent)
                .accessibilityHidden(true)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var statistics: some View {
        VStack(alignment: .leading, spacing: 12) {
            pair {
                stat(SessionMessages.durationLabel, content.durationText)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(SessionMessages.durationLabel)
                    .accessibilityValue(content.spokenDurationText)
            } second: {
                stat(SessionMessages.completedLabel, String(content.doneCount),
                     spokenLabel: SessionMessages.spokenCompletedText(content.doneCount))
            }
            Divider()
            pair {
                stat(SessionMessages.skippedLabel, String(content.skippedCount),
                     spokenLabel: SessionMessages.spokenSkippedText(content.skippedCount))
            } second: {
                stat(SessionMessages.volumeLabel, content.volumeText)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(SessionMessages.volumeLabel)
                    .accessibilityValue(content.spokenVolumeText)
            }
            if content.notPerformedCount > 0 {
                Divider()
                Text(SessionMessages.notPerformedText(content.notPerformedCount))
                    .foregroundStyle(ElectricLime.secondaryText)
                    .accessibilityLabel(SessionMessages.spokenNotPerformedText(content.notPerformedCount))
            }
        }
        .padding(.vertical, 8)
    }

    private func pair<First: View, Second: View>(
        @ViewBuilder _ first: () -> First, @ViewBuilder second: () -> Second
    ) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
        return layout {
            first()
            Divider()
            second()
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func stat(_ title: String, _ value: String, spokenLabel: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(ElectricLime.secondaryText)
                .accessibilityHidden(true)
            Text(value)
                .font(.title2.bold().monospacedDigit())
                .minimumScaleFactor(0.75)
                .accessibilityLabel(spokenLabel ?? title)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var actions: some View {
        VStack(spacing: 8) {
            if content.canSave {
                Button(action: onSave) {
                    Label(SessionMessages.saveButton, systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(ElectricLime.accent)
                .foregroundStyle(.black)
            } else {
                Text(SessionMessages.cannotSaveNote)
                    .font(.footnote)
                    .foregroundStyle(ElectricLime.secondaryText)
                    .multilineTextAlignment(.center)
                Button(role: .destructive, action: onDiscard) {
                    Text(SessionMessages.discardButton).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(ElectricLime.destructive)
                .foregroundStyle(.black)
                .accessibilityIdentifier(UITestingContract.Identifier.summaryDiscardWorkout)
                .sessionConfirmation($confirmation, onConfirm: onConfirm)
            }
            Button(action: onBackToWorkout) {
                Text(SessionMessages.backToWorkoutButton).frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .foregroundStyle(.white)
        }
        .font(.headline)
        .controlSize(.large)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

private func previewContent(
    done: Int, skipped: Int = 0, notPerformed: Int = 0, volume: Double, duration: TimeInterval
) -> SessionSummaryContent {
    let entries = (0..<(done + skipped + notPerformed)).map { index in
        let status: SetStatus = index < done ? .done : (index < done + skipped ? .skipped : .notPerformed)
        return SessionSnapshot.Entry(
            id: UUID(), exerciseIndex: 0, setIndex: index, exerciseID: nil,
            planned: SetValues(reps: 10, kg: 60, restSeconds: 90),
            actualReps: status == .done ? 10 : nil, actualKg: status == .done ? volume / Double(max(done, 1) * 10) : nil,
            status: status, completedAt: .now)
    }
    let start = Date(timeIntervalSince1970: 0)
    let snapshot = SessionSnapshot(
        startedAt: start, endedAt: start.addingTimeInterval(duration), exerciseCount: 1, entries: entries)
    return SessionSummaryContent(SessionStats(snapshot, now: start))
}

private func previewContentWithRecords() -> SessionSummaryContent {
    let bench = UUID(), press = UUID()
    let start = Date(timeIntervalSince1970: 1_000_000)
    func entry(_ index: Int, _ exercise: UUID, _ exerciseIndex: Int, _ reps: Int, _ kg: Double) -> SessionSnapshot.Entry {
        SessionSnapshot.Entry(
            id: UUID(), exerciseIndex: exerciseIndex, setIndex: index, exerciseID: exercise,
            planned: SetValues(reps: reps, kg: kg, restSeconds: 90), actualReps: reps, actualKg: kg, status: .done,
            completedAt: start)
    }
    let snapshot = SessionSnapshot(
        startedAt: start, endedAt: start + 3_000, exerciseCount: 2,
        entries: [entry(0, bench, 0, 8, 72.5), entry(1, bench, 0, 8, 72.5), entry(0, press, 1, 10, 40)])
    let earlier = ExercisePerformance(
        exerciseID: bench, sessionID: UUID(), startedAt: start - 86_400,
        sets: [.init(id: UUID(), reps: 8, kg: 60)])
    return SessionSummaryContent(
        SessionStats(snapshot, now: start), snapshot: snapshot, sessionID: UUID(), history: [earlier],
        names: [bench: "Bench Press", press: "Overhead Press"])
}

#Preview("Complete") {
    SessionSummaryView(
        workoutName: "Push Day", content: previewContent(done: 8, skipped: 1, volume: 4_250, duration: 3_900),
        onSave: {}, onDiscard: {}, onBackToWorkout: {}, confirmation: .constant(nil), onConfirm: { _ in })
}

#Preview("Ended early") {
    SessionSummaryView(
        workoutName: "Push Day", content: previewContent(done: 3, notPerformed: 5, volume: 1_800, duration: 1_500),
        onSave: {}, onDiscard: {}, onBackToWorkout: {}, confirmation: .constant(nil), onConfirm: { _ in })
}

#Preview("Nothing done") {
    SessionSummaryView(
        workoutName: "Upper Body Hypertrophy and Mobility Day",
        content: previewContent(done: 0, skipped: 4, volume: 0, duration: 45),
        onSave: {}, onDiscard: {}, onBackToWorkout: {}, confirmation: .constant(nil), onConfirm: { _ in })
}

#Preview("Accessibility text size") {
    SessionSummaryView(
        workoutName: "Push Day", content: previewContent(done: 8, skipped: 1, volume: 4_250, duration: 3_900),
        onSave: {}, onDiscard: {}, onBackToWorkout: {}, confirmation: .constant(nil), onConfirm: { _ in })
        .dynamicTypeSize(.accessibility3)
}

#Preview("With sets to review") {
    SessionSummaryView(
        workoutName: "Push Day", content: previewContent(done: 8, skipped: 1, volume: 4_250, duration: 3_900),
        onSave: {}, onDiscard: {}, onBackToWorkout: {}, confirmation: .constant(nil), onConfirm: { _ in },
        onReview: {})
}

#Preview("With new records") {
    SessionSummaryView(
        workoutName: "Push Day", content: previewContentWithRecords(),
        onSave: {}, onDiscard: {}, onBackToWorkout: {}, confirmation: .constant(nil), onConfirm: { _ in })
}

#Preview("New records, accessibility text size") {
    SessionSummaryView(
        workoutName: "Push Day", content: previewContentWithRecords(),
        onSave: {}, onDiscard: {}, onBackToWorkout: {}, confirmation: .constant(nil), onConfirm: { _ in })
        .dynamicTypeSize(.accessibility3)
}
