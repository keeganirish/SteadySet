import XCTest

/// Settings end to end: change the defaults, add a place, then erase everything and land back on setup.
final class SettingsTests: XCTestCase {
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
    func test_settings_eraseAllData_returnsToSetup() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)

        openTab("Settings", in: app)
        let units = app.segmentedControls["settings.units"]
        XCTAssertTrue(units.waitForExistence(timeout: timeout))
        units.buttons["Kilograms"].tap()
        app.steppers["settings.rest"].buttons.element(boundBy: 1).tap()
        attachScreenshot(of: app, named: "9 Settings")

        // Delete All Data is the last section, below the fold on smaller screens.
        let erase = app.buttons["settings.erase"]
        app.swipeUp()
        XCTAssertTrue(erase.waitForExistence(timeout: timeout))
        erase.tap()
        let confirm = app.sheets.buttons["Delete All Data"]
        XCTAssertTrue(confirm.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "10 Delete all data")
        confirm.tap()

        XCTAssertTrue(app.buttons["onboarding.skip"].waitForExistence(timeout: timeout))
    }

    @MainActor
    func test_settings_privacy_explainsWhereDataGoes() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)

        openTab("Settings", in: app)
        let privacy = app.buttons["settings.privacy"]
        XCTAssertTrue(app.segmentedControls["settings.units"].waitForExistence(timeout: timeout))
        app.swipeUp()
        XCTAssertTrue(privacy.waitForExistence(timeout: timeout))
        XCTAssertTrue(app.descendants(matching: .any)["settings.safety"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["settings.support"].exists)
        privacy.tap()

        XCTAssertTrue(app.staticTexts["Stays on This iPhone"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Privacy")

        // The policy link is the last row, up to two screens down on a small iPhone.
        app.swipeUp()
        app.swipeUp()
        XCTAssertTrue(app.descendants(matching: .any)["privacy.policy"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Privacy policy link")
    }

    @MainActor
    func test_settings_findPlanAfterSkippingSetup_addsRoutines() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)

        openTab("Settings", in: app)
        tap("settings.training.findPlan", in: app)
        tap("onboarding.goal.strength", in: app)
        tap("onboarding.experience.experienced", in: app)
        tap("onboarding.continue", in: app)
        tap("onboarding.equipment.dumbbells", in: app)
        tap("onboarding.continue", in: app)
        tap("onboarding.units.kg", in: app)
        tap("onboarding.plan.start", in: app)

        openTab("Routines", in: app)
        XCTAssertTrue(app.staticTexts["Full Body A"].waitForExistence(timeout: timeout))
    }

    @MainActor
    private func tap(_ identifier: String, in app: XCUIApplication) {
        let button = app.buttons[identifier]
        XCTAssertTrue(button.waitForExistence(timeout: timeout))
        button.tap()
    }
}
