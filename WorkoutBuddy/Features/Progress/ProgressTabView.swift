import SwiftData
import SwiftUI

private enum ProgressRoute: Hashable {
    case exercise(UUID)
}

struct ProgressTabView: View {
    @Environment(\.modelContext) private var context
    // Include archived exercises. A rename or archive updates the list independently of history.
    @Query private var exercises: [Exercise]
    @Query private var sessions: [WorkoutSession]
    @State private var lastDates: [UUID: Date]?
    @State private var searchText = ""

    init() {
        _sessions = Query(HistoryLibrary.finishedDescriptor())
    }

    var body: some View {
        NavigationStack {
            list(lastDates ?? [:])
                .navigationTitle("Progress")
                .searchable(text: $searchText)
                .navigationDestination(for: ProgressRoute.self) { route in
                    switch route {
                    case .exercise(let id): ExerciseProgressView(exerciseID: id)
                    }
                }
        }
        .task(id: sessions.map(\.id)) {
            lastDates = ProgressRules.lastDates(of: RecordsLibrary(context: context).performances())
        }
    }

    private func list(_ dates: [UUID: Date]) -> some View {
        let eligible = exercises.filter { dates[$0.id] != nil }
        let sections = ExerciseGrouping.grouped(eligible, matching: searchText)
        return List {
            ForEach(sections) { section in
                Section(section.group.displayName) {
                    ForEach(section.exercises) { exercise in
                        if let date = dates[exercise.id] {
                            row(exercise, date: date)
                        }
                    }
                }
            }
        }
        .overlay {
            if lastDates != nil && eligible.isEmpty {
                ContentUnavailableView(
                    "No progress yet", systemImage: "chart.line.uptrend.xyaxis",
                    description: Text("Complete a workout to see your progress here."))
            } else if sections.isEmpty && !searchText.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
    }

    private func row(_ exercise: Exercise, date: Date) -> some View {
        let lastDone = "Last done \(Formatters.shortDate(date))"
        return NavigationLink(value: ProgressRoute.exercise(exercise.id)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                if exercise.isArchived {
                    Text("Archived").font(.caption).foregroundStyle(.secondary)
                }
                Text(lastDone).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityLabel(exercise.name)
        .accessibilityValue(exercise.isArchived ? "Archived, \(lastDone)" : lastDone)
    }
}

#Preview("With archived duplicate") {
    ProgressTabView().modelContainer(ProgressPreviewData.make().container)
}

#Preview("Empty") {
    ProgressTabView().modelContainer(ExercisePreviewData.container())
}

#Preview("Accessibility size") {
    ProgressTabView()
        .modelContainer(ProgressPreviewData.make().container)
        .dynamicTypeSize(.accessibility3)
}
