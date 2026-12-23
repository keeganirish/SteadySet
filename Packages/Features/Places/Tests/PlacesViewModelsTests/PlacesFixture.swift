import Domain
import DomainTestDoubles
import Foundation
import PlacesViewModels

/// A store, clock and ID sequence shared by one test.
struct PlacesFixture {
    private static let nowSeconds: TimeInterval = 1_797_000_000
    static let now = Date(timeIntervalSince1970: nowSeconds)

    let stores = InMemoryStores()
    let ids = SequentialIDs()
    let dependencies: PlacesDependencies
    let revisions: RevisionClock

    init() {
        let ids = ids
        revisions = RevisionClock(resuming: nil, node: ids.make(), now: { Self.now }, persist: { _ in })
        dependencies = PlacesDependencies(
            stores: (stores, stores),
            revisions: revisions,
            now: { Self.now },
            makeID: { ids.make() },
            defaultName: { $0?.tier == .bodyweight ? "Home" : "Gym" }
        )
    }
}
