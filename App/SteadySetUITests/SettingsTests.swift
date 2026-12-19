import XCTest

/// Settings end to end: change the defaults, then erase everything and land back on setup.
final class SettingsTests: XCTestCase {
    private let timeout: TimeInterval = 10

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func test_settings_eraseAllData_returnsToSetup() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)

        app.tabBars.buttons["Settings"].tap()
        let units = app.segmentedControls["settings.units"]
        XCTAssertTrue(units.waitForExistence(timeout: timeout))
        units.buttons["Kilograms"].tap()
        app.steppers["settings.rest"].buttons.element(boundBy: 1).tap()
        attachScreenshot(of: app, named: "9 Settings")

        app.buttons["settings.erase"].tap()
        let confirm = app.sheets.buttons["Delete All Data"]
        XCTAssertTrue(confirm.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "10 Delete all data")
        confirm.tap()

        XCTAssertTrue(app.buttons["onboarding.skip"].waitForExistence(timeout: timeout))
    }
}
