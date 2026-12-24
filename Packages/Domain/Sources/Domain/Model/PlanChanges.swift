/// New or changed records of the person's plan, saved together so it is never half changed.
public struct PlanChanges: Sendable {
    /// Routines and their versions; one with `deletedAt` set is hidden from then on.
    public var routines: [Routine]
    /// Weekdays of My Week.
    public var days: [PlannedDay]
    /// Dates trained at another place than usual.
    public var switchedDays: [SwitchedDay]
    /// Places to train; one with `deletedAt` set is hidden from then on.
    public var places: [GymProfile]
    /// The person's own exercises that the routines need.
    public var exercises: [Exercise]

    /// Collects the records to save.
    public init(
        routines: [Routine] = [],
        days: [PlannedDay] = [],
        switchedDays: [SwitchedDay] = [],
        places: [GymProfile] = [],
        exercises: [Exercise] = []
    ) {
        self.routines = routines
        self.days = days
        self.switchedDays = switchedDays
        self.places = places
        self.exercises = exercises
    }
}
