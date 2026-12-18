import Domain
import Foundation
import SwiftData
import Testing

@testable import Persistence

final class ProfileRepositoryTests {
    private let start = Date(timeIntervalSince1970: 1_797_000_000)
    // A model context doesn't keep its container alive, so the test owns the container and
    // reaches the store through it.
    private let container: ModelContainer
    private var profiles: ProfileRepository { ProfileRepository(modelContainer: container) }
    private var clock = HybridLogicalClock(node: StoreFixture.id(99))

    init() throws {
        container = try PersistentStore.makeContainer(at: .inMemory)
    }

    private func profile(weeklyTarget: Int) -> UserProfile {
        UserProfile(
            id: StoreFixture.id(1),
            weightUnit: .pounds,
            weeklyTarget: weeklyTarget,
            revision: clock.tick(now: start)
        )
    }

    @Test("There's no profile until one is saved")
    func emptyStore() async throws {
        #expect(try await profiles.profile() == nil)
    }

    @Test("A saved profile comes back, and a later edit replaces it")
    func saveAndEdit() async throws {
        try await profiles.save(profile(weeklyTarget: 3))
        let edited = profile(weeklyTarget: 5)
        try await profiles.save(edited)

        #expect(try await profiles.profile() == edited)
    }

    @Test("An out-of-range weekly target is rejected")
    func validation() async {
        let invalid = profile(weeklyTarget: 0)

        await #expect(throws: PersistenceError.invalid(ValidationError(field: .weeklyTarget))) {
            try await self.profiles.save(invalid)
        }
    }
}
