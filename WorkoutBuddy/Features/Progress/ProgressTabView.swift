import SwiftData
import SwiftUI

private enum ProgressRoute: Hashable {
    case exercise(UUID)
}

struct ProgressTabView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.tabReselection) private var tabReselection
    // Include archived exercises. A rename or archive updates the list independently of history.
    @Query private var exercises: [Exercise]
    @Query private var sessions: [WorkoutSession]
    @State private var lastDates: [UUID: Date]?
    @State private var searchText = ""
    @State private var path: [ProgressRoute] = []

    init() {
        _sessions = Query(HistoryLibrary.finishedDescriptor())
    }

    var body: some View {
        NavigationStack(path: $path) {
            list(lastDates ?? [:])
                .navigationTitle("Progress")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        ElectricLime.PageTitle("Progress")
                    }
                }
                .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always),
                            prompt: "Search exercises")
                .environment(\.colorScheme, .dark)
                .toolbarColorScheme(.dark, for: .navigationBar, .tabBar)
                .toolbarBackground(ElectricLime.background, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .navigationDestination(for: ProgressRoute.self) { route in
                    switch route {
                    case .exercise(let id): ExerciseProgressView(exerciseID: id)
                    }
                }
        }
        .onChange(of: tabReselection) { path.removeAll() }
        .task(id: sessions.map(\.id)) {
            lastDates = ProgressRules.lastDates(of: RecordsLibrary(context: context).performances())
        }
    }

    private func list(_ dates: [UUID: Date]) -> some View {
        let eligible = exercises.filter { dates[$0.id] != nil }
        let sections = ExerciseGrouping.grouped(eligible, matching: searchText)
        return List {
            ForEach(sections) { section in
                Section {
                    ForEach(section.exercises) { exercise in
                        if let date = dates[exercise.id] {
                            row(exercise, date: date)
                        }
                    }
                } header: {
                    ElectricLime.SectionHeading(section.group.displayName)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(ElectricLime.background.ignoresSafeArea())
        .overlay {
            if lastDates != nil && eligible.isEmpty {
                ContentUnavailableView(
                    "No progress yet", systemImage: "chart.line.uptrend.xyaxis",
                    description: Text("Complete a workout to see your progress here."))
            } else if lastDates != nil && sections.isEmpty && !searchText.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
    }

    private func row(_ exercise: Exercise, date: Date) -> some View {
        let lastDone = "Last done \(Formatters.shortDate(date))"
        return NavigationLink(value: ProgressRoute.exercise(exercise.id)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name).font(.headline)
                if exercise.isArchived {
                    Text("Archived").font(.caption).foregroundStyle(ElectricLime.secondaryText)
                }
                Text(lastDone).font(.subheadline).foregroundStyle(ElectricLime.secondaryText)
            }
            .padding(.vertical, 6)
            .frame(minHeight: 44, alignment: .leading)
        }
        .listRowBackground(ElectricLime.card)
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
