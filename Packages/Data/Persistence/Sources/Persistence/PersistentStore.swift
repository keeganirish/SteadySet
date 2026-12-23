import SwiftData

typealias ExerciseEntity = SchemaV1.ExerciseEntity
typealias RoutineEntity = SchemaV1.RoutineEntity
typealias PlannedDayEntity = SchemaV1.PlannedDayEntity
typealias SwitchedDayEntity = SchemaV1.SwitchedDayEntity
typealias PastScheduleEntity = SchemaV1.PastScheduleEntity
typealias WorkoutEntity = SchemaV1.WorkoutEntity
typealias WorkoutSetEntity = SchemaV1.WorkoutSetEntity
typealias BodyMetricEntity = SchemaV1.BodyMetricEntity
typealias GymProfileEntity = SchemaV1.GymProfileEntity
typealias UserProfileEntity = SchemaV1.UserProfileEntity

enum MigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

/// Where SteadySet keeps its data on device.
public enum PersistentStore {
    /// Where the store lives.
    public enum Location: Sendable {
        /// The App Group container, shared with the widgets and Live Activity.
        case appGroup(identifier: String)
        /// Discarded when the container is released; for tests and previews.
        case inMemory
    }

    /// Opens the store, migrating it to the current schema first.
    ///
    /// CloudKit is switched off explicitly: the default would start mirroring to iCloud as soon as
    /// the app gained an iCloud entitlement, bypassing the Supabase sync and its RLS (S-01).
    public static func makeContainer(at location: Location) throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration =
            switch location {
            case .appGroup(let identifier):
                ModelConfiguration(schema: schema, groupContainer: .identifier(identifier), cloudKitDatabase: .none)
            case .inMemory:
                ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            }
        return try ModelContainer(for: schema, migrationPlan: MigrationPlan.self, configurations: [configuration])
    }
}
