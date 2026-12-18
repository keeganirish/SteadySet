import Domain
import Foundation
import SwiftData

/// The SwiftData-backed ``ProfileStore``.
@ModelActor
public actor ProfileRepository: ProfileStore {
    /// The one stored profile; if a sync ever leaves two, the lowest ID wins on every device.
    public func profile() throws(PersistenceError) -> UserProfile? {
        try modelContext.fetchMapped(FetchDescriptor<UserProfileEntity>())
            .min { $0.id.uuidString < $1.id.uuidString }?
            .domainValue()
    }

    /// Validates and saves; a stale revision is skipped.
    public func save(_ profile: UserProfile) throws(PersistenceError) {
        try modelContext.atomically { () throws(PersistenceError) in
            try modelContext.stage(profile, as: UserProfileEntity.self)
        }
    }
}
