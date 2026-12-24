import Domain
import DomainTestDoubles
import Foundation

@testable import RoutinesViewModels

/// A store, clock and ID sequence shared by one test.
struct RoutinesFixture {
    private static let nowSeconds: TimeInterval = 1_797_000_000
    static let now = Date(timeIntervalSince1970: nowSeconds)

    static let shareLink: SharedWorkoutLink = {
        var page = URLComponents()
        (page.scheme, page.host, page.path) = ("https", "example.com", "/workout/")
        guard let url = page.url else { preconditionFailure("The test page isn't a URL.") }
        return SharedWorkoutLink(page: url)
    }()

    let stores = InMemoryStores()
    let ids = SequentialIDs()
    let dependencies: RoutinesDependencies

    /// `equipment` is what the person chose in setup; `nil` when they skipped it.
    init(equipment: Set<Equipment>? = nil) {
        let ids = ids
        let preferences = Preferences(
            unit: Preferences.standard.unit,
            rest: Preferences.standard.rest,
            equipment: equipment
        )
        dependencies = RoutinesDependencies(
            exercises: stores,
            routines: stores,
            workouts: stores,
            revisions: RevisionClock(resuming: nil, node: ids.make(), now: { Self.now }, persist: { _ in }),
            now: { Self.now },
            makeID: { ids.make() },
            preferences: { preferences },
            shareLink: Self.shareLink
        )
    }

    var bench: Exercise {
        get throws {
            guard let bench = ExerciseLibrary.exercises.first else { throw FixtureError.emptyLibrary }
            return bench
        }
    }
}

enum FixtureError: Error {
    case emptyLibrary
}
