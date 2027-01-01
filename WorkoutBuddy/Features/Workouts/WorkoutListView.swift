import SwiftData
import SwiftUI

/// The Workouts tab: all active templates by name, with the detail screen pushed on top.
struct WorkoutListView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.tabReselection) private var tabReselection
    @Query(filter: #Predicate<Workout> { !$0.isSoftDeleted }) private var workouts: [Workout]

    /// IDs, not models: the destination looks the template up again, so a deleted one can't leave a dangling value.
    @State private var path: [UUID] = []
    @State private var creating = false
    @State private var pendingDeletion: Workout?
    @State private var failure: Error?

    private var library: WorkoutLibrary { WorkoutLibrary(context: context) }

    var body: some View {
        NavigationStack(path: $path) {
            let sorted = WorkoutListRules.sortedByName(workouts)
            List(Array(sorted.enumerated()), id: \.element.id) { index, workout in
                NavigationLink(value: workout.id) {
                    HStack {
                        row(for: workout)
                        Spacer(minLength: 0)
                        if !typeSize.isAccessibilitySize {
                            Text(String(format: "%02d", index + 1))
                                .font(.system(size: 62, weight: .black).width(.compressed).italic())
                                .foregroundStyle(.white.opacity(0.25))
                                .fixedSize()
                                .accessibilityHidden(true)
                        }
                    }
                    .padding(.vertical, 6)
                }
                .listRowSeparator(.hidden)
                .listRowBackground(RoundedRectangle(cornerRadius: 20).fill(ElectricLime.card))
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button("Delete") { pendingDeletion = workout }
                        .tint(.red)
                }
            }
            .listStyle(.insetGrouped)
            .listRowSpacing(16)
            .contentMargins(.top, 12, for: .scrollContent)
            .scrollContentBackground(.hidden)
            .background(ElectricLime.background.ignoresSafeArea())
            .overlay {
                if workouts.isEmpty {
                    ContentUnavailableView {
                        Label("No Workouts", systemImage: "dumbbell")
                    } description: {
                        Text("Create a workout to plan your sets.")
                    } actions: {
                        Button("New Workout") { creating = true }
                            .buttonStyle(.borderedProminent)
                            .tint(ElectricLime.accent)
                            .foregroundStyle(.black)
                    }
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                HStack {
                    ElectricLime.PageTitle("Workouts")
                    Spacer()
                    Button { creating = true } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(width: 44, height: 44)
                            .background(ElectricLime.accent, in: Circle())
                    }
                    .accessibilityLabel("New Workout")
                    .accessibilityIdentifier(UITestingContract.addWorkoutButton)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(ElectricLime.background)
            }
            .environment(\.colorScheme, .dark)
            .toolbarColorScheme(.dark, for: .tabBar)
            .toolbar(.hidden, for: .navigationBar)
            .navigationTitle("Workouts")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: UUID.self) { id in
                destination(for: id)
            }
            .sheet(isPresented: $creating) { WorkoutEditorView(workout: nil) }
            .workoutDeletionAlert($pendingDeletion, library: library, onFailure: { failure = $0 })
            .errorAlert($failure, message: WorkoutMessages.failureMessage(for:))
        }
        .onChange(of: tabReselection) { path.removeAll() }
    }

    // MARK: Rows

    private func row(for workout: Workout) -> some View {
        let subtitle = WorkoutListRules.subtitle(
            exerciseCount: workout.exercises.filter { $0.exercise != nil }.count,
            canStart: library.canStart(workout),
            lastPerformed: library.lastPerformed(workout))
        return VStack(alignment: .leading, spacing: 6) {
            Text(workout.name)
                .font(ElectricLime.cardTitle)
                .foregroundStyle(.white)
            // Only the symbol is orange: the words stay in the secondary style for contrast, and the
            // warning doesn't rely on colour alone.
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                if subtitle.needsExercises {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .accessibilityHidden(true)
                }
                Text(subtitle.text)
            }
            .font(.subheadline)
            .foregroundStyle(ElectricLime.secondaryText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(workout.name)
        .accessibilityValue(subtitle.spokenText)
    }

    // MARK: Destination

    @ViewBuilder
    private func destination(for id: UUID) -> some View {
        if let workout = library.workout(id: id) {
            WorkoutDetailView(workout: workout, onDeleted: { path = WorkoutListRules.path(afterDeleting: id, from: path) })
        } else {
            ContentUnavailableView("Workout Not Found", systemImage: "dumbbell")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(ElectricLime.background.ignoresSafeArea())
                .environment(\.colorScheme, .dark)
        }
    }
}

#Preview("List") {
    WorkoutListView()
        .modelContainer(WorkoutPreviewData.container())
}

#Preview("Empty") {
    WorkoutListView()
        .modelContainer(ExercisePreviewData.container())
}
