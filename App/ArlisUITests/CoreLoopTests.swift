import XCTest

/// The v1 loop end to end: create a routine, log a set, finish, see it on the summary and in history.
final class CoreLoopTests: XCTestCase {
    private let exerciseName = "Barbell Bench Press"

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func test_coreLoop_createRoutineLogSetAndFinish_showsInHistory() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)

        openTab("Routines", showing: app.buttons["routines.new"].firstMatch, in: app)
        createRoutine(named: "Push Day", in: app)
        planFirstDay(with: "Push Day", in: app)
        attachScreenshot(of: app, named: "3 Routines")
        copyShareLink(in: app)

        startFirstRoutine(in: app)
        let check = app.buttons["log.set.check"].firstMatch
        XCTAssertTrue(check.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "4 Workout – prefilled sets")

        check.tap()
        allowNotificationsIfAsked()
        let skip = app.buttons["rest.skip"]
        if !skip.waitForExistence(timeout: timeout) { tap(check, showing: skip) }
        checkSpokenRest(in: app)
        attachScreenshot(of: app, named: "5 Set checked – resting")

        closeScreen(with: skip)
        tapThrough(["log.finish", "Save Workout"], in: app)
        attachScreenshot(of: app, named: "6 Finish options")
        tapThrough(["Save Workout", "recap.done"], in: app)
        closeRecap(in: app)

        openTab("Summary", showing: app.buttons["dashboard.next.start"], in: app)
        XCTAssertTrue(app.descendants(matching: .any)["dashboard.muscles"].exists)
        attachScreenshot(of: app, named: "7 Summary after a workout")

        reviewHistory(in: app)
    }

    /// VoiceOver reads the time left from the countdown's value, since its label replaces the digits.
    @MainActor
    private func checkSpokenRest(in app: XCUIApplication) {
        let value = app.descendants(matching: .any)["Rest remaining"].firstMatch.value as? String ?? ""
        XCTAssertTrue(value.contains("minute") || value.contains("second"), "Rest countdown value: \(value)")
    }

    /// Gives the first day of My Week `routine`, so the week shows it.
    @MainActor
    private func planFirstDay(with routine: String, in app: XCUIApplication) {
        let day = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'week.day.'")).firstMatch
        let rest = app.buttons["dayPicker.rest"]
        tap(day, showing: rest)
        attachScreenshot(of: app, named: "3a Day choices")
        tap(app.buttons["dayPicker.routine"].firstMatch, until: "exists == false", of: rest)
        XCTAssertTrue(becomesTrue("label CONTAINS '\(routine)'", of: day))
    }

    /// Finds the workout in history, charts its exercise, then starts it again.
    @MainActor
    private func reviewHistory(in app: XCUIApplication) {
        let calendarToggle = app.buttons["history.calendar.toggle"]
        openTab("History", showing: calendarToggle, in: app)
        XCTAssertTrue(app.staticTexts["Push Day"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "8 History")
        let calendar = app.descendants(matching: .any)["history.calendar"]
        tap(calendarToggle, showing: calendar)
        attachScreenshot(of: app, named: "8b History calendar")
        tap(calendarToggle, until: "exists == false", of: calendar)
        openProgressChart(in: app)
        startAgain(in: app)
    }

    /// Waits for the saved workout's recap, opens and saves its end time, and closes it.
    @MainActor
    private func closeRecap(in app: XCUIApplication) {
        let done = app.buttons["recap.done"]
        XCTAssertTrue(done.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "6b Workout recap")
        tapThrough(["endTime", "endTime.save"], in: app)
        attachScreenshot(of: app, named: "6c End time")
        closeScreen(with: app.buttons["endTime.save"])
        closeScreen(with: done)
    }

    /// Opens the logged workout from history and its exercise's progress chart.
    @MainActor
    private func openProgressChart(in app: XCUIApplication) {
        let progress = app.buttons["progress.open"].firstMatch
        tap(app.staticTexts["Push Day"], showing: progress)
        tap(progress, showing: app.descendants(matching: .any)["progress.chart"])
        attachScreenshot(of: app, named: "9 Exercise progress")
    }

    /// Closes the past workout and starts a new one like it from its row in history.
    @MainActor
    private func startAgain(in app: XCUIApplication) {
        let done = app.buttons["Done"]
        tap(app.navigationBars.buttons.element(boundBy: 0), showing: done)
        closeScreen(with: done)
        let again = app.buttons["history.repeat"]
        openMenu(of: app.staticTexts["Push Day"], showing: again)
        tap(again, showing: app.buttons["log.set.check"].firstMatch)
        attachScreenshot(of: app, named: "10 Started again from history")
    }

    @MainActor
    func test_emptyWorkout_addExercise_showsItsSets() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)

        openTab("Routines", showing: app.buttons["routines.startEmpty"], in: app)
        tapThrough(["routines.startEmpty", "log.addExercise"], in: app)
        attachScreenshot(of: app, named: "Empty workout")
        let exercise = app.buttons.containing(.staticText, identifier: exerciseName).firstMatch
        tap(app.buttons["log.addExercise"], showing: exercise)
        // The set rows exist while the picker still covers them, and a long press then is lost.
        tap(exercise, until: "exists == false", of: app.searchFields["Search exercises"])

        XCTAssertTrue(app.buttons["log.set.check"].firstMatch.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Empty workout – exercise added")
        showPlates(in: app)
        swapExercise(in: app)
    }

    /// Closes the plates sheet and swaps the bench press for a dumbbell press.
    @MainActor
    private func swapExercise(in app: XCUIApplication) {
        let plates = app.descendants(matching: .any)["plates"]
        tap(app.buttons["Done"].firstMatch, until: "exists == false", of: plates)
        let replacement = app.buttons["Incline Dumbbell Press"]
        tap(app.buttons["log.swap"].firstMatch, showing: replacement)
        tap(replacement, showing: app.staticTexts["Incline Dumbbell Press"])
        attachScreenshot(of: app, named: "Exercise swapped")
    }

    /// Long-presses the first set of a barbell lift and opens its plates.
    @MainActor
    private func showPlates(in app: XCUIApplication) {
        let show = app.buttons["Show Plates"]
        openMenu(of: app.staticTexts["Set 1"].firstMatch, showing: show)
        tap(show, showing: app.descendants(matching: .any)["plates"])
        attachScreenshot(of: app, named: "Plates")
    }

    @MainActor
    func test_bodyWeight_logEntry_showsItsValue() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)

        let field = app.textFields["weight.field"]
        tap(app.buttons["dashboard.weight"], showing: field)
        enter("180", into: field, in: app)
        tap(app.buttons["weight.log"], showing: app.staticTexts["180 lb"].firstMatch)
        attachScreenshot(of: app, named: "Body weight")
    }

    @MainActor
    private func copyShareLink(in app: XCUIApplication) {
        let share = app.buttons["routines.shareOne"].firstMatch
        // My Week above the list names the routine too, so its exercise finds the right row.
        let routine = app.staticTexts[exerciseName].firstMatch
        if !routine.exists { app.swipeUp() }
        openMenu(of: routine, showing: share)
        let copy = app.buttons["share.copy"].firstMatch
        tap(share, showing: copy)
        tap(copy, showing: app.buttons["Link Copied"].firstMatch)
        attachScreenshot(of: app, named: "3 Share routines")
        tap(app.buttons["share.done"].firstMatch, until: "exists == false", of: copy)
    }
}
