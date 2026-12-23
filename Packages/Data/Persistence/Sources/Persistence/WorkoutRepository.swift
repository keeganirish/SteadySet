import Domain
import Foundation
import SwiftData

/// The SwiftData-backed ``WorkoutStore``. Runs on its own actor so saves never block the UI.
@ModelActor
public actor WorkoutRepository: WorkoutStore {
    /// The most recently started workout that has no end time.
    public func unfinishedWorkout() throws(PersistenceError) -> Workout? {
        var descriptor = FetchDescriptor<WorkoutEntity>(
            predicate: #Predicate { $0.endedAt == nil && $0.deletedAt == nil },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetchMapped(descriptor).first?.domainValue()
    }

    /// Finished, live workouts, newest first, for history and last-session lookups.
    public func finishedWorkouts() throws(PersistenceError) -> [Workout] {
        let descriptor = FetchDescriptor<WorkoutEntity>(
            predicate: #Predicate { $0.endedAt != nil && $0.deletedAt == nil },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        return try modelContext.fetchMapped(descriptor).map { workout throws(PersistenceError) in
            try workout.domainValue()
        }
    }

    /// Live sets of a workout, ordered by position.
    public func sets(inWorkout workoutID: UUID) throws(PersistenceError) -> [WorkoutSet] {
        let descriptor = FetchDescriptor<WorkoutSetEntity>(
            predicate: #Predicate { $0.workoutID == workoutID && $0.deletedAt == nil },
            sortBy: [SortDescriptor(\.position)]
        )
        return try modelContext.fetchMapped(descriptor).map { set throws(PersistenceError) in try set.domainValue() }
    }

    /// Live sets of every live workout, ordered by position.
    public func setsByWorkout() throws(PersistenceError) -> [UUID: [WorkoutSet]] {
        let hidden = try deletedWorkoutIDs()
        let descriptor = FetchDescriptor<WorkoutSetEntity>(
            predicate: #Predicate { $0.deletedAt == nil },
            sortBy: [SortDescriptor(\.position)]
        )
        let sets = try modelContext.fetchMapped(descriptor)
            .filter { !hidden.contains($0.workoutID) }
            .map { set throws(PersistenceError) in try set.domainValue() }
        return Dictionary(grouping: sets) { $0.workoutID }
    }

    /// Live sets of an exercise across all live workouts.
    ///
    /// Deleting a workout doesn't touch its sets, so they're filtered here; otherwise a deleted
    /// session could still be offered as "last time".
    public func sets(ofExercise exerciseID: UUID) throws(PersistenceError) -> [WorkoutSet] {
        let hidden = try deletedWorkoutIDs()
        let descriptor = FetchDescriptor<WorkoutSetEntity>(
            predicate: #Predicate { $0.exerciseID == exerciseID && $0.deletedAt == nil }
        )
        return try modelContext.fetchMapped(descriptor)
            .filter { !hidden.contains($0.workoutID) }
            .map { set throws(PersistenceError) in try set.domainValue() }
    }

    private func deletedWorkoutIDs() throws(PersistenceError) -> Set<UUID> {
        let descriptor = FetchDescriptor<WorkoutEntity>(predicate: #Predicate { $0.deletedAt != nil })
        return try Set(modelContext.fetchMapped(descriptor).map(\.id))
    }

    /// Validates and saves the workout and its sets atomically; stale revisions are skipped.
    public func save(_ workout: Workout, sets: [WorkoutSet]) throws(PersistenceError) {
        try modelContext.atomically { () throws(PersistenceError) in
            try modelContext.stage(workout, as: WorkoutEntity.self)
            for set in sets {
                try modelContext.stage(set, as: WorkoutSetEntity.self)
            }
        }
    }

    /// Validates and saves one set; a stale revision is skipped.
    public func save(_ set: WorkoutSet) throws(PersistenceError) {
        try modelContext.atomically { () throws(PersistenceError) in
            try modelContext.stage(set, as: WorkoutSetEntity.self)
        }
    }
}
