import Foundation
import SwiftData

/// The first on-disk schema. Frozen once shipped: any change adds `SchemaV2` and a migration
/// stage with a test (A-07), so an update can never silently drop a logged set.
///
/// Every value is stored in a plain column type: enums by raw value, weights in grams and
/// revisions as their sortable text, so the store never depends on how Swift encodes a type.
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [
            ExerciseEntity.self,
            RoutineEntity.self,
            WorkoutEntity.self,
            WorkoutSetEntity.self,
        ]
    }

    @Model
    final class ExerciseEntity {
        @Attribute(.unique) var id: UUID
        var name: String
        var muscleGroup: String
        var equipment: String
        var weightUnit: String?
        var defaultRestSeconds: Int?
        var deletedAt: Date?
        var revision: String

        init(id: UUID, name: String, muscleGroup: String, equipment: String, revision: String) {
            self.id = id
            self.name = name
            self.muscleGroup = muscleGroup
            self.equipment = equipment
            self.revision = revision
        }
    }

    @Model
    final class RoutineEntity {
        @Attribute(.unique) var id: UUID
        var name: String
        /// JSON, because a routine's exercises sync and resolve as one record with it.
        var exercises: Data
        var gymProfileID: UUID?
        var deletedAt: Date?
        var revision: String

        init(id: UUID, name: String, exercises: Data, revision: String) {
            self.id = id
            self.name = name
            self.exercises = exercises
            self.revision = revision
        }
    }

    @Model
    final class WorkoutEntity {
        @Attribute(.unique) var id: UUID
        var routineID: UUID?
        var gymProfileID: UUID?
        var startedAt: Date
        var endedAt: Date?
        var note: String?
        var deletedAt: Date?
        var revision: String

        init(id: UUID, startedAt: Date, revision: String) {
            self.id = id
            self.startedAt = startedAt
            self.revision = revision
        }
    }

    @Model
    final class WorkoutSetEntity {
        @Attribute(.unique) var id: UUID
        var workoutID: UUID
        var exerciseID: UUID
        var position: Int
        var kind: String
        var reps: Int
        var grams: Int
        var rpe: Double?
        var note: String?
        var completedAt: Date?
        var deletedAt: Date?
        var revision: String

        init(id: UUID, workoutID: UUID, exerciseID: UUID, kind: String, revision: String) {
            self.id = id
            self.workoutID = workoutID
            self.exerciseID = exerciseID
            self.position = 0
            self.kind = kind
            self.reps = 0
            self.grams = 0
            self.revision = revision
        }
    }
}
