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
        let name = app.textFields["placeEditor.name"]
        XCTAssertTrue(name.waitForExistence(timeout: timeout))
        name.tap()
        name.typeText("Hotel")
        attachScreenshot(of: app, named: "New place")
        app.buttons["placeEditor.save"].tap()

        let hotel = app.buttons.containing(.staticText, identifier: "Hotel").firstMatch
        XCTAssertTrue(hotel.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Places")
        waitUntilGone(name)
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
        let name = app.textFields["placeEditor.name"]
        XCTAssertTrue(name.waitForExistence(timeout: timeout))
        name.tap()
        name.typeText("Hotel")
        app.switches["placeEditor.equipment.dumbbell"].switches.firstMatch.tap()
        app.buttons["placeEditor.save"].tap()
        waitUntilGone(name)
        attachScreenshot(of: app, named: "Review a version")
        app.buttons["switchPlace.save"].tap()

        XCTAssertTrue(app.staticTexts["Dumbbell Bench Press"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Workout at the hotel")
    }
}
