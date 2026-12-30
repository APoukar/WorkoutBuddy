import Foundation
import SwiftData

/// Builds on the one saved Legs workout in WorkoutPreviewData. Back Squat has one point, and
/// Overhead Press has history only outside the initial three months.
@MainActor
enum ProgressPreviewData {
    struct Preview {
        let container: ModelContainer
        let benchID: UUID
        let singleID: UUID
        let emptyRangeID: UUID
        let bodyweightID: UUID
    }

    static func make(now: Date = .now) -> Preview {
        let container = WorkoutPreviewData.container()
        let context = container.mainContext
        let calendar = Calendar.current
        guard let bench = ExercisePreviewData.benchPress(in: container),
              let squat = WorkoutPreviewData.exercise(named: "Back Squat", in: container),
              let press = WorkoutPreviewData.exercise(named: "Overhead Press", in: container),
              let crunch = WorkoutPreviewData.exercise(named: "Crunch", in: container),
              let push = WorkoutPreviewData.workout(named: "Push Day", in: container),
              let core = WorkoutPreviewData.workout(named: "Core", in: container)
        else { fatalError("Missing workout preview data") }

        func session(_ workout: Workout, daysAgo: Int) -> WorkoutSession {
            let start = calendar.date(byAdding: .day, value: -daysAgo, to: now)!
            let session = WorkoutSession(
                workout: workout, startedAt: start, endedAt: start + 1200, status: .completed)
            context.insert(session)
            return session
        }

        func add(_ exercise: Exercise, to session: WorkoutSession, reps: Int, kg: Double) {
            let row = SessionExercise(order: session.exercises.count, exercise: exercise)
            context.insert(row)
            row.session = session
            for index in 0..<3 {
                let set = SessionSet(
                    order: index, plannedReps: reps, plannedKg: kg, plannedRestSeconds: 90,
                    actualReps: reps - index, actualKg: kg, status: .done,
                    completedAt: session.startedAt + Double(row.order * 600 + (index + 1) * 180))
                context.insert(set)
                set.sessionExercise = row
            }
        }

        let workouts: [(daysAgo: Int, reps: Int, kg: Double)] = [
            (236, 10, 40), (182, 8, 47.5), (140, 10, 50), (103, 8, 55),
            (84, 8, 57.5), (77, 9, 60), (70, 10, 60), (63, 8, 62.5),
            (56, 10, 65), (49, 8, 67.5), (42, 12, 55), (35, 9, 65),
            (26, 10, 67.5), (19, 8, 70), (12, 10, 70), (4, 8, 75),
        ]
        // The list distinguishes two exercises with the same name by archive status.
        let archived = Exercise(name: bench.name, muscleGroup: bench.muscleGroup, isCustom: true, isArchived: true)
        context.insert(archived)
        add(archived, to: session(push, daysAgo: 260), reps: 10, kg: 30)
        for workout in workouts {
            let pushDay = session(push, daysAgo: workout.daysAgo)
            add(bench, to: pushDay, reps: workout.reps, kg: workout.kg)
            if workout.daysAgo > 100 {
                add(press, to: pushDay, reps: 8, kg: 35)
            }
        }
        for daysAgo in [45, 28, 14, 2] {
            add(crunch, to: session(core, daysAgo: daysAgo), reps: 15, kg: 0)
        }
        do { try context.save() } catch { fatalError("Could not save progress previews: \(error)") }
        return Preview(
            container: container, benchID: bench.id, singleID: squat.id, emptyRangeID: press.id,
            bodyweightID: crunch.id)
    }
}
