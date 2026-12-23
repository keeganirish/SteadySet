import Domain
import Foundation
import Observation

/// The places the person trains and the equipment each has.
@MainActor
@Observable
public final class PlacesModel {
    /// Every place, the default first. The default is there before the person has set one up, as
    /// their setup answers describe it.
    public private(set) var places: [GymProfile] = []
    /// The last error, until the screen shows it and clears it.
    public var failure: PlacesFailure?

    private let dependencies: PlacesDependencies

    /// Places backed by `dependencies`.
    public init(dependencies: PlacesDependencies) {
        self.dependencies = dependencies
    }

    /// Reads the places from storage.
    public func load() async {
        do {
            places = try await dependencies.places()
        } catch {
            failure = .loadFailed
        }
    }

    /// A form for `place`, or for a new one when `nil`.
    public func makeDraft(for place: GymProfile?) -> PlaceDraft {
        place.map(PlaceDraft.init) ?? PlaceDraft(id: dependencies.makeID())
    }

    /// Saves `draft`; returns whether it was saved. The default place is stored with the first
    /// change, so later setup answers no longer alter it.
    public func save(_ draft: PlaceDraft) async -> Bool {
        guard draft.canSave else { return false }
        let revision = await dependencies.revisions.next()
        let place = GymProfile(
            id: draft.id,
            name: draft.trimmedName,
            equipment: draft.equipment,
            revision: revision
        )
        var changed = [place]
        if !place.isDefault, var standard = places.first(where: \.isDefault) {
            standard.revision = revision
            changed.append(standard)
        }
        return await save(PlanChanges(places: changed))
    }

    /// Deletes `place` and the versions made for it. Past workouts stay, and days planned there
    /// go back to the default place.
    public func remove(_ place: GymProfile) async -> Bool {
        guard !place.isDefault else { return false }
        let revision = await dependencies.revisions.next()
        var removed = place
        removed.deletedAt = dependencies.time.now()
        removed.revision = revision
        do {
            let versions = try await dependencies.stores.routines.routines()
                .filter { $0.gymProfileID == place.id }
                .map { version in
                    var version = version
                    version.deletedAt = removed.deletedAt
                    version.revision = revision
                    return version
                }
            return await save(PlanChanges(routines: versions, places: [removed]))
        } catch {
            failure = .loadFailed
            return false
        }
    }

    private func save(_ changes: PlanChanges) async -> Bool {
        do {
            try await dependencies.stores.routines.save(changes)
        } catch {
            failure = .saveFailed
            return false
        }
        await load()
        return true
    }
}

extension PlacesDependencies {
    /// Stored places, the default first, or the default as setup describes it when none is stored.
    func places() async throws -> [GymProfile] {
        let stored = try await stores.routines.places()
        if let standard = stored.first(where: \.isDefault) {
            return [standard] + stored.filter { !$0.isDefault }
        }
        let training = try await stores.profiles.profile()?.training
        let standard = GymProfile.standard(
            named: defaultName(training),
            for: training,
            revision: await revisions.next()
        )
        return [standard] + stored
    }
}
