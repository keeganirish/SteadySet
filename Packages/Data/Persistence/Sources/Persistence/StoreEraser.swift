import Domain
import Foundation
import SwiftData

/// The SwiftData-backed ``DataEraser``.
@ModelActor
public actor StoreEraser: DataEraser {
    /// Deletes every record of every model in one save, so a failure leaves the store as it was.
    public func eraseAll() throws(PersistenceError) {
        try modelContext.atomically { () throws(PersistenceError) in
            do {
                try modelContext.delete(model: WorkoutSetEntity.self)
                try modelContext.delete(model: WorkoutEntity.self)
                try modelContext.delete(model: RoutineEntity.self)
                try modelContext.delete(model: PlannedDayEntity.self)
                try modelContext.delete(model: SwitchedDayEntity.self)
                try modelContext.delete(model: PastScheduleEntity.self)
                try modelContext.delete(model: ExerciseEntity.self)
                try modelContext.delete(model: BodyMetricEntity.self)
                try modelContext.delete(model: GymProfileEntity.self)
                try modelContext.delete(model: UserProfileEntity.self)
            } catch {
                throw .storeFailed
            }
        }
    }
}
