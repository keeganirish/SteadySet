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
        let places = app.buttons["settings.places"]
        openTab("Settings", showing: places, in: app)
        let add = app.buttons["places.add"]
        tap(places, showing: add)
        let name = app.textFields["placeEditor.name"]
        tap(add, showing: name)
        enter("Hotel", into: name, in: app)
        attachScreenshot(of: app, named: "New place")
        closeScreen(with: app.buttons["placeEditor.save"])

        let hotel = app.buttons.containing(.staticText, identifier: "Hotel").firstMatch
        XCTAssertTrue(hotel.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Places")
        tap(hotel, showing: name)
        app.swipeUp()
        let confirm = app.sheets.buttons["Delete Place"]
        tap(app.buttons["placeEditor.delete"], showing: confirm)
        tap(confirm, until: "exists == false", of: hotel)
    }

    @MainActor
    func test_trainSomewhereElse_newPlace_replacesExercises() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)
        openTab("Routines", showing: app.buttons["routines.new"].firstMatch, in: app)
        createRoutine(named: "Push Day", in: app)
        startFirstRoutine(in: app)

        tapThrough(["log.more", "log.trainElsewhere", "switchPlace.add"], in: app)
        let name = app.textFields["placeEditor.name"]
        tap(app.buttons["switchPlace.add"], showing: name)
        enter("Hotel", into: name, in: app)
        let dumbbells = app.switches["placeEditor.equipment.dumbbell"].switches.firstMatch
        tap(dumbbells, until: "value == '1'", of: dumbbells)
        closeScreen(with: app.buttons["placeEditor.save"])
        attachScreenshot(of: app, named: "Review a version")
        closeScreen(with: app.buttons["switchPlace.save"])

        XCTAssertTrue(app.staticTexts["Dumbbell Bench Press"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Workout at the hotel")
    }
}
