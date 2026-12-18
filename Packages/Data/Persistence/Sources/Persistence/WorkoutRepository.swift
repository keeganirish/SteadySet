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

    /// Live sets of a workout, ordered by position.
    public func sets(inWorkout workoutID: UUID) throws(PersistenceError) -> [WorkoutSet] {
        let descriptor = FetchDescriptor<WorkoutSetEntity>(
            predicate: #Predicate { $0.workoutID == workoutID && $0.deletedAt == nil },
            sortBy: [SortDescriptor(\.position)]
        )
        return try modelContext.fetchMapped(descriptor).map { set throws(PersistenceError) in try set.domainValue() }
    }

    /// Live sets of an exercise across all workouts.
    public func sets(ofExercise exerciseID: UUID) throws(PersistenceError) -> [WorkoutSet] {
        let descriptor = FetchDescriptor<WorkoutSetEntity>(
            predicate: #Predicate { $0.exerciseID == exerciseID && $0.deletedAt == nil }
        )
        return try modelContext.fetchMapped(descriptor).map { set throws(PersistenceError) in try set.domainValue() }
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
