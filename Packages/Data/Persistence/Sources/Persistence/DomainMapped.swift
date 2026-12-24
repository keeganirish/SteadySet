import Domain
import Foundation
import SwiftData

/// An entity that stores one Domain record, so repositories can save any of them the same way.
protocol DomainMapped: PersistentModel {
    associatedtype Value: Identifiable & Revisioned & Validatable

    init(_ value: Value) throws(PersistenceError)
    func update(from value: Value) throws(PersistenceError)
    func domainValue() throws(PersistenceError) -> Value
    static func descriptor(id: Value.ID) -> FetchDescriptor<Self>
}

extension ModelContext {
    /// Inserts `value`, or updates the stored row if `value` is the newer revision.
    ///
    /// An older revision is dropped rather than written, so a late-arriving sync or a stale
    /// screen can never roll back a newer edit.
    func stage<Entity: DomainMapped>(_ value: Entity.Value, as entity: Entity.Type) throws(PersistenceError) {
        do {
            try value.validate()
        } catch {
            throw .invalid(error)
        }
        guard let existing = try fetchMapped(Entity.descriptor(id: value.id)).first else {
            insert(try Entity(value))
            return
        }
        if try existing.domainValue().revision < value.revision {
            try existing.update(from: value)
        }
    }

    func fetchMapped<Entity: PersistentModel>(
        _ descriptor: FetchDescriptor<Entity>
    ) throws(PersistenceError) -> [Entity] {
        do {
            return try fetch(descriptor)
        } catch {
            throw .storeFailed
        }
    }

    /// Applies `changes` and saves them together, or rolls all of them back (D-03).
    func atomically(_ changes: () throws(PersistenceError) -> Void) throws(PersistenceError) {
        do throws(PersistenceError) {
            try changes()
        } catch {
            rollback()
            throw error
        }
        do {
            try save()
        } catch {
            rollback()
            throw .storeFailed
        }
    }
}

extension WorkoutEntity: DomainMapped {
    static func descriptor(id: UUID) -> FetchDescriptor<WorkoutEntity> {
        FetchDescriptor(predicate: #Predicate { $0.id == id })
    }
}

extension WorkoutSetEntity: DomainMapped {
    static func descriptor(id: UUID) -> FetchDescriptor<WorkoutSetEntity> {
        FetchDescriptor(predicate: #Predicate { $0.id == id })
    }
}

extension ExerciseEntity: DomainMapped {
    static func descriptor(id: UUID) -> FetchDescriptor<ExerciseEntity> {
        FetchDescriptor(predicate: #Predicate { $0.id == id })
    }
}

extension UserProfileEntity: DomainMapped {
    static func descriptor(id: UUID) -> FetchDescriptor<UserProfileEntity> {
        FetchDescriptor(predicate: #Predicate { $0.id == id })
    }
}

extension BodyMetricEntity: DomainMapped {
    static func descriptor(id: UUID) -> FetchDescriptor<BodyMetricEntity> {
        FetchDescriptor(predicate: #Predicate { $0.id == id })
    }
}

extension RoutineEntity: DomainMapped {
    static func descriptor(id: UUID) -> FetchDescriptor<RoutineEntity> {
        FetchDescriptor(predicate: #Predicate { $0.id == id })
    }
}

extension PlannedDayEntity: DomainMapped {
    static func descriptor(id: Weekday) -> FetchDescriptor<PlannedDayEntity> {
        let weekday = id.rawValue
        return FetchDescriptor(predicate: #Predicate { $0.weekday == weekday })
    }
}

extension SwitchedDayEntity: DomainMapped {
    static func descriptor(id: CalendarDay) -> FetchDescriptor<SwitchedDayEntity> {
        let day = id.encoded
        return FetchDescriptor(predicate: #Predicate { $0.day == day })
    }
}

extension GymProfileEntity: DomainMapped {
    static func descriptor(id: UUID) -> FetchDescriptor<GymProfileEntity> {
        FetchDescriptor(predicate: #Predicate { $0.id == id })
    }
}
