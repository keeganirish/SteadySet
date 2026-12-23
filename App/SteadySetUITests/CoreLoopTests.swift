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

        openTab("Routines", in: app)
        createRoutine(named: "Push Day", in: app)
        planFirstDay(with: "Push Day", in: app)
        attachScreenshot(of: app, named: "3 Routines")
        copyShareLink(in: app)

        app.buttons["routines.start"].firstMatch.tap()
        let check = app.buttons["log.set.check"].firstMatch
        XCTAssertTrue(check.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "4 Workout – prefilled sets")

        check.tap()
        allowNotificationsIfAsked()
        XCTAssertTrue(app.buttons["rest.skip"].waitForExistence(timeout: timeout))
        checkSpokenRest(in: app)
        attachScreenshot(of: app, named: "5 Set checked – resting")

        app.buttons["rest.skip"].tap()
        app.buttons["log.finish"].tap()
        // The finish options animate in; tapping before they exist fails the test intermittently.
        let save = app.buttons["Save Workout"]
        XCTAssertTrue(save.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "6 Finish options")
        save.tap()
        closeRecap(in: app)

        openTab("Summary", in: app)
        XCTAssertTrue(app.buttons["dashboard.next.start"].waitForExistence(timeout: timeout))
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
        XCTAssertTrue(day.waitForExistence(timeout: timeout))
        day.tap()
        let rest = app.buttons["dayPicker.rest"]
        XCTAssertTrue(rest.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "3a Day choices")
        app.buttons["dayPicker.routine"].firstMatch.tap()
        waitUntilGone(rest)
        XCTAssertTrue(day.label.contains(routine))
    }

    /// Finds the workout in history, charts its exercise, then starts it again.
    @MainActor
    private func reviewHistory(in app: XCUIApplication) {
        openTab("History", in: app)
        XCTAssertTrue(app.staticTexts["Push Day"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "8 History")
        let calendarToggle = app.buttons["history.calendar.toggle"]
        calendarToggle.tap()
        XCTAssertTrue(app.descendants(matching: .any)["history.calendar"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "8b History calendar")
        calendarToggle.tap()
        openProgressChart(in: app)
        startAgain(in: app)
    }

    /// Waits for the saved workout's recap, opens and saves its end time, and closes it.
    @MainActor
    private func closeRecap(in app: XCUIApplication) {
        let done = app.buttons["recap.done"]
        XCTAssertTrue(done.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "6b Workout recap")
        app.buttons["endTime"].tap()
        let save = app.buttons["endTime.save"]
        XCTAssertTrue(save.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "6c End time")
        save.tap()
        waitUntilGone(save)
        done.tap()
        waitUntilGone(done)
    }

    /// Opens the logged workout from history and its exercise's progress chart.
    @MainActor
    private func openProgressChart(in app: XCUIApplication) {
        app.staticTexts["Push Day"].tap()
        let progress = app.buttons["progress.open"].firstMatch
        XCTAssertTrue(progress.waitForExistence(timeout: timeout))
        progress.tap()
        XCTAssertTrue(app.descendants(matching: .any)["progress.chart"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "9 Exercise progress")
    }

    /// Closes the past workout and starts a new one like it from its row in history.
    @MainActor
    private func startAgain(in app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: timeout))
        done.tap()
        waitUntilGone(done)
        let again = app.buttons["history.repeat"]
        openMenu(of: app.staticTexts["Push Day"], showing: again)
        again.tap()
        XCTAssertTrue(app.buttons["log.set.check"].firstMatch.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "10 Started again from history")
    }

    @MainActor
    func test_emptyWorkout_addExercise_showsItsSets() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)

        openTab("Routines", in: app)
        let startEmpty = app.buttons["routines.startEmpty"]
        XCTAssertTrue(startEmpty.waitForExistence(timeout: timeout))
        startEmpty.tap()

        let addExercise = app.buttons["log.addExercise"]
        XCTAssertTrue(addExercise.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Empty workout")
        addExercise.tap()
        let exercise = app.buttons.containing(.staticText, identifier: exerciseName).firstMatch
        XCTAssertTrue(exercise.waitForExistence(timeout: timeout))
        exercise.tap()
        // The set rows exist while the picker still covers them, and a long press then is lost.
        waitUntilGone(app.searchFields["Search exercises"])

        XCTAssertTrue(app.buttons["log.set.check"].firstMatch.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Empty workout – exercise added")
        showPlates(in: app)
        swapExercise(in: app)
    }

    /// Closes the plates sheet and swaps the bench press for a dumbbell press.
    @MainActor
    private func swapExercise(in app: XCUIApplication) {
        let done = app.buttons["Done"].firstMatch
        done.tap()
        waitUntilGone(app.descendants(matching: .any)["plates"])
        app.buttons["log.swap"].firstMatch.tap()
        let replacement = app.buttons["Incline Dumbbell Press"]
        XCTAssertTrue(replacement.waitForExistence(timeout: timeout))
        replacement.tap()
        XCTAssertTrue(app.staticTexts["Incline Dumbbell Press"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Exercise swapped")
    }

    /// Long-presses the first set of a barbell lift and opens its plates.
    @MainActor
    private func showPlates(in app: XCUIApplication) {
        let show = app.buttons["Show Plates"]
        openMenu(of: app.staticTexts["Set 1"].firstMatch, showing: show)
        show.tap()
        XCTAssertTrue(app.descendants(matching: .any)["plates"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Plates")
    }

    @MainActor
    func test_bodyWeight_logEntry_showsItsValue() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)

        let card = app.buttons["dashboard.weight"]
        XCTAssertTrue(card.waitForExistence(timeout: timeout))
        card.tap()
        let field = app.textFields["weight.field"]
        XCTAssertTrue(field.waitForExistence(timeout: timeout))
        field.tap()
        field.typeText("180")
        app.buttons["weight.log"].tap()
        XCTAssertTrue(app.staticTexts["180 lb"].firstMatch.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Body weight")
    }

    @MainActor
    private func copyShareLink(in app: XCUIApplication) {
        let share = app.buttons["routines.shareOne"].firstMatch
        openMenu(of: app.staticTexts["Push Day"].firstMatch, showing: share)
        share.tap()

        let copy = app.buttons["share.copy"].firstMatch
        XCTAssertTrue(copy.waitForExistence(timeout: timeout))
        copy.tap()
        XCTAssertTrue(app.buttons["Link Copied"].firstMatch.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "3 Share routines")
        app.buttons["share.done"].firstMatch.tap()
        waitUntilGone(copy)
    }

    @MainActor
    private func createRoutine(named name: String, in app: XCUIApplication) {
        let newRoutine = app.buttons["routines.new"].firstMatch
        XCTAssertTrue(newRoutine.waitForExistence(timeout: timeout))
        newRoutine.tap()

        let nameField = app.textFields["routineEditor.name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: timeout))
        nameField.tap()
        nameField.typeText(name)

        app.buttons["routineEditor.addExercise"].tap()
        let exercise = app.buttons.containing(.staticText, identifier: exerciseName).firstMatch
        XCTAssertTrue(exercise.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "2 Exercise picker")
        exercise.tap()

        XCTAssertTrue(app.staticTexts[exerciseName].waitForExistence(timeout: timeout))
        app.buttons["routineEditor.save"].tap()
    }

    /// The workout screen slides away after saving; a tab tapped during that animation is lost.
    @MainActor
    private func waitUntilGone(_ element: XCUIElement) {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: timeout), .completed)
    }

    /// The first rest asks for notification permission; the alert belongs to SpringBoard.
    @MainActor
    private func allowNotificationsIfAsked() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: timeout) {
            allow.tap()
        }
    }
}
