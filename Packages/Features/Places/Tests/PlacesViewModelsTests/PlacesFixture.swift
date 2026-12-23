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
    let calendar: Calendar

    init() {
        let ids = ids
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.firstWeekday = Weekday.sunday.rawValue
        self.calendar = calendar
        revisions = RevisionClock(resuming: nil, node: ids.make(), now: { Self.now }, persist: { _ in })
        dependencies = PlacesDependencies(
            stores: .init(routines: stores, exercises: stores, workouts: stores, profiles: stores),
            revisions: revisions,
            time: ({ Self.now }, calendar),
            makeID: { ids.make() },
            defaultName: { $0?.tier == .bodyweight ? "Home" : "Gym" }
        )
    }
}
