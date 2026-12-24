import Testing

struct AppChangeTests {
    @Test(
        "Restoring a backup or revisiting setup reads everything again",
        arguments: [.backupRestored, .setupRevisited] as [AppChange]
    )
    func readsEverything(change: AppChange) {
        #expect(Set(change.outdatedParts) == Set(AppChange.Part.allCases))
    }

    @Test("A changed unit applies before anything shows a weight", arguments: AppChange.allCases)
    func readsPreferencesFirst(change: AppChange) {
        let parts = change.outdatedParts

        #expect(!parts.contains(.preferences) || parts.first == .preferences)
    }

    @Test("Closing the workout screen updates every tab that shows workouts")
    func updatesTabsAfterWorkout() {
        #expect(Set(AppChange.workoutScreenClosed.outdatedParts) == [.routines, .history, .summary, .widgets])
    }

    @Test("Starting or ending a workout updates the streak in the app and its widgets")
    func updatesStreak() {
        #expect(Set(AppChange.workoutStartedOrEnded.outdatedParts) == [.summary, .widgets])
    }

    @Test("Coming forward updates the summary, whose day may have passed")
    func updatesDay() {
        #expect(AppChange.cameForward.outdatedParts == [.summary])
    }

    @Test("Workouts saved from a link update the routines and what's due next")
    func updatesPlan() {
        #expect(Set(AppChange.workoutsReceived.outdatedParts) == [.routines, .summary, .widgets])
    }

    @Test("Launching and leaving the app update the widgets", arguments: [.launched, .leftApp] as [AppChange])
    func updatesWidgets(change: AppChange) {
        #expect(change.outdatedParts == [.widgets])
    }
}
