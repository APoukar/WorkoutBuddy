import SwiftData
import SwiftUI

/// A saved session (F6): name, start, duration, volume and every set as done, with the plan where it differs,
/// and a Delete button. The view keeps `SessionDetailContent` (a value), not the model, so a deleted session
/// is never read and the screen doesn't flip to "Workout Not Found" while it pops; the model is looked up
/// again by ID only when Delete is confirmed.
struct SessionDetailView: View {
    let sessionID: UUID
    /// Called after a successful delete, so the caller can pop this screen.
    let onDeleted: () -> Void
    /// A saved workout on another tab may unlock progress for a previously skipped exercise.
    var finishedIDs: [UUID] = []
    @State private var loadedIDs: [UUID] = []

    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .caption) private var trophySize: CGFloat = 11
    @State private var content: SessionDetailContent?
    /// Set once the first lookup has run, so "Not Found" doesn't flash before it.
    @State private var loaded = false
    @State private var confirmingDelete = false
    @State private var error: Error?

    private var library: HistoryLibrary { HistoryLibrary(context: context) }

    var body: some View {
        Group {
            if let content {
                list(content)
            } else if loaded {
                ContentUnavailableView {
                    Label(HistoryMessages.notFoundTitle, systemImage: "calendar.badge.exclamationmark")
                }
            } else {
                Color.clear
            }
        }
        .historyChrome()
        .navigationTitle(content?.workoutName ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1) }
            if content != nil {
                ToolbarItem(placement: .primaryAction) {
                    Button(role: .destructive) {
                        confirmingDelete = true
                    } label: {
                        Label(HistoryMessages.deleteButton, systemImage: "trash")
                    }
                    .tint(ElectricLime.destructive)
                    .accessibilityIdentifier(UITestingContract.Identifier.historyDeleteSession)
                }
            }
        }
        .alert(HistoryMessages.deleteTitle, isPresented: $confirmingDelete) {
            Button(HistoryMessages.cancelButton, role: .cancel) {}
            Button(HistoryMessages.deleteButton, role: .destructive) { delete() }
        } message: {
            Text(content.map { HistoryMessages.deleteMessage(startedAt: $0.startedAt) } ?? "")
        }
        .errorAlert($error, message: SessionMessages.failureMessage(for:))
        .onAppear(perform: reload)
        .onChange(of: finishedIDs) { reload() }
    }

    private func list(_ content: SessionDetailContent) -> some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    ElectricLime.PageTitle(content.workoutName, wraps: true)
                    Text(content.startText)
                        .font(.subheadline)
                        .foregroundStyle(ElectricLime.secondaryText)
                    if let endedEarly = content.endedEarlyText {
                        Label(endedEarly, systemImage: "stop.circle")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(ElectricLime.destructive)
                    }
                }
                // Keep the date clear of the grouped row’s rounded bottom corners.
                .padding(.bottom, 16)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            .listSectionSpacing(0)

            Section {
                statistics(content)
                    .listRowBackground(ElectricLime.card)
            }

            ForEach(content.sections) { section in
                Section {
                    ForEach(section.rows) { row in setRow(row) }
                    if let record = section.volumeRecord {
                        Label(record.text, systemImage: "trophy")
                            .font(.subheadline)
                            .foregroundStyle(ElectricLime.accent)
                            .accessibilityLabel(record.spokenText)
                    }
                    if let id = section.progressExerciseID {
                        NavigationLink(value: HistoryRoute.exercise(id)) {
                            Label("Show Progress", systemImage: "chart.line.uptrend.xyaxis")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(ElectricLime.accent)
                                .frame(minHeight: 44, alignment: .leading)
                        }
                        .accessibilityLabel("Show \(section.name) progress")
                        .accessibilityIdentifier(UITestingContract.Identifier.historyShowProgress(section: section.id))
                    }
                } header: {
                    ElectricLime.SectionHeading(section.name)
                }
                .listRowBackground(ElectricLime.card)
            }
            SessionRecordsSection(
                title: RecordMessages.recordsAchievedHeader, records: content.records, limeBackgroundOpacity: 0.16
            )
            .environment(\.usesLimeControls, true)
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(16)
        .scrollContentBackground(.hidden)
    }

    private func statistics(_ content: SessionDetailContent) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        return layout {
            stat(SessionMessages.durationLabel, value: content.durationText, spoken: content.spokenDurationText)
            Divider()
            stat(SessionMessages.volumeLabel, value: content.volumeText, spoken: content.spokenVolumeText)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 6)
    }

    private func stat(_ title: String, value: String, spoken: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(ElectricLime.secondaryText)
            Text(value)
                .font(.title2.bold().monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(spoken)
    }

    @ViewBuilder
    private func setRow(_ row: SessionDetailContent.SetRow) -> some View {
        let title = HStack(spacing: 6) {
            Text(row.title).font(.subheadline.weight(.semibold))
            if !row.recordKinds.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: trophySize))
                    Text("PR")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(.black)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(ElectricLime.accent, in: Capsule())
            }
        }
        let primary = Text(row.primaryText)
            .font(.body.weight(row.status == .done ? .semibold : .regular))
            .foregroundStyle(row.status == .done ? Color.white : ElectricLime.secondaryText)
        let planned = row.plannedText.map {
            Text($0).font(.subheadline).foregroundStyle(ElectricLime.secondaryText)
        }
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                // Too wide for two columns: stack the row.
                VStack(alignment: .leading, spacing: 2) {
                    title
                    primary
                    planned
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(alignment: .firstTextBaseline) {
                    title
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        primary
                        planned
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.spokenText)
    }

    /// Builds the content from the store. A session that can't be found after it was shown keeps its content.
    private func reload() {
        defer { loaded = true }
        guard let session = library.session(id: sessionID) else { return }
        let sessions = SessionLibrary(context: context)
        // Saved sets are immutable, but the names may have changed on another tab.
        let names = sessions.exerciseNames(of: session)
        if loadedIDs == finishedIDs, let content, content.workoutName == HistoryMessages.workoutName(session.workout?.name),
            content.sections.allSatisfy({ section in
                section.name == (section.exerciseID.flatMap { names[$0] } ?? SessionMessages.fallbackExerciseName)
            }) {
            return
        }
        let snapshot = sessions.snapshot(of: session)
        let exerciseIDs = Set(snapshot.entries.compactMap(\.exerciseID))
        let history = RecordsLibrary(context: context).performances(exerciseIDs: exerciseIDs)
        loadedIDs = finishedIDs
        content = SessionDetailContent(
            snapshot, workoutName: session.workout?.name, exerciseNames: names,
            sessionID: sessionID, history: history)
    }

    private func delete() {
        // Already gone: nothing to delete, just leave the screen.
        guard let session = library.session(id: sessionID) else {
            onDeleted()
            return
        }
        // An in-progress session isn't history: `HistoryLibrary.delete` would do nothing, so don't leave the screen.
        guard session.status == .completed || session.status == .endedEarly else { return }
        do {
            try library.delete(session)
            onDeleted()
        } catch {
            ErrorLogging.log(error, action: "Deleting session", category: "history")
            self.error = error
        }
    }
}

private struct DetailPreview: View {
    let preview = HistoryPreviewData.make()
    let pick: (HistoryPreviewData.Preview) -> UUID

    var body: some View {
        NavigationStack {
            SessionDetailView(sessionID: pick(preview), onDeleted: {})
        }
        .modelContainer(preview.container)
    }
}

#Preview("Completed") { DetailPreview(pick: \.completedID) }

#Preview("Personal records") { DetailPreview(pick: \.recordsID) }

#Preview("Ended early") { DetailPreview(pick: \.endedEarlyID) }

#Preview("Bodyweight, deleted template") { DetailPreview(pick: \.bodyweightID) }

#Preview("Ended early, accessibility size") {
    DetailPreview(pick: \.endedEarlyID).dynamicTypeSize(.accessibility3)
}
