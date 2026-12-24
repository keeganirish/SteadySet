import XCTest

/// Settings end to end: change the defaults, then erase everything and land back on setup.
final class SettingsTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func test_settings_eraseAllData_returnsToSetup() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)

        let kilograms = app.segmentedControls["settings.units"].buttons["Kilograms"]
        openTab("Settings", showing: kilograms, in: app)
        tap(kilograms, until: "isSelected == true", of: kilograms)
        app.steppers["settings.rest"].buttons.element(boundBy: 1).tap()
        attachScreenshot(of: app, named: "9 Settings")

        // Delete All Data is the last section, below the fold on smaller screens.
        let erase = app.buttons["settings.erase"]
        app.swipeUp()
        let confirm = app.sheets.buttons["Delete All Data"]
        tap(erase, showing: confirm)
        attachScreenshot(of: app, named: "10 Delete all data")
        tap(confirm, showing: app.buttons["onboarding.skip"])
    }

    @MainActor
    func test_settings_privacy_explainsWhereDataGoes() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)

        openTab("Settings", showing: app.segmentedControls["settings.units"], in: app)
        let privacy = app.buttons["settings.privacy"]
        app.swipeUp()
        XCTAssertTrue(privacy.waitForExistence(timeout: timeout))
        XCTAssertTrue(app.descendants(matching: .any)["settings.safety"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["settings.support"].exists)
        tap(privacy, showing: app.staticTexts["Stays on This iPhone"])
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

        findPlan(in: app)
        openTab("Routines", showing: app.buttons["routines.new"].firstMatch, in: app)
        XCTAssertTrue(app.staticTexts["Full Body A"].waitForExistence(timeout: timeout))
    }

    @MainActor
    func test_autofill_fillsMyWeekFromSavedRoutines() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)
        findPlan(in: app)

        let autofill = app.buttons["week.autofill"]
        openTab("Routines", showing: autofill, in: app)
        tap(autofill, showing: app.staticTexts["Full Body A, matches your strength goal"])
        attachScreenshot(of: app, named: "Autofill")
        tap(app.buttons["onboarding.plan.start"], showing: app.staticTexts["My Week filled"])
        attachScreenshot(of: app, named: "Autofill undo")
    }

    /// Starts a plan from Settings: strength, experienced, the suggested days, dumbbells, kilograms.
    @MainActor
    private func findPlan(in app: XCUIApplication) {
        let find = "settings.training.findPlan"
        openTab("Settings", showing: app.buttons[find], in: app)
        tapThrough(
            [
                find, "onboarding.goal.strength", "onboarding.experience.experienced", "onboarding.continue",
                "onboarding.equipment.dumbbells", "onboarding.continue", "onboarding.units.kg", "onboarding.plan.start",
            ],
            in: app
        )
        closeScreen(with: app.buttons["onboarding.plan.start"])
    }
}
