import XCTest

/// Places end to end: add and delete one in Settings, and move a workout to a new one.
final class PlacesTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func test_places_addAndDelete() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)
        openTab("Settings", in: app)
        app.buttons["settings.places"].tap()

        let add = app.buttons["places.add"]
        XCTAssertTrue(add.waitForExistence(timeout: timeout))
        add.tap()
        enter("Hotel", into: app.textFields["placeEditor.name"], in: app)
        attachScreenshot(of: app, named: "New place")
        closeScreen(with: app.buttons["placeEditor.save"])

        let hotel = app.buttons.containing(.staticText, identifier: "Hotel").firstMatch
        XCTAssertTrue(hotel.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Places")
        hotel.tap()
        let delete = app.buttons["placeEditor.delete"]
        app.swipeUp()
        XCTAssertTrue(delete.waitForExistence(timeout: timeout))
        delete.tap()
        app.sheets.buttons["Delete Place"].tap()
        waitUntilGone(hotel)
    }

    @MainActor
    func test_trainSomewhereElse_newPlace_replacesExercises() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)
        openTab("Routines", in: app)
        createRoutine(named: "Push Day", in: app)
        startFirstRoutine(in: app)

        let more = app.buttons["log.more"]
        XCTAssertTrue(more.waitForExistence(timeout: timeout))
        more.tap()
        app.buttons["log.trainElsewhere"].tap()
        let addPlace = app.buttons["switchPlace.add"]
        XCTAssertTrue(addPlace.waitForExistence(timeout: timeout))
        addPlace.tap()
        enter("Hotel", into: app.textFields["placeEditor.name"], in: app)
        turnOn(app.switches["placeEditor.equipment.dumbbell"].switches.firstMatch)
        closeScreen(with: app.buttons["placeEditor.save"])
        attachScreenshot(of: app, named: "Review a version")
        closeScreen(with: app.buttons["switchPlace.save"])

        XCTAssertTrue(app.staticTexts["Dumbbell Bench Press"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Workout at the hotel")
    }
}
