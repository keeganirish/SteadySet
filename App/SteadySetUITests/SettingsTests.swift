import XCTest

/// Settings end to end: change the unit and default rest.
final class SettingsTests: XCTestCase {
    private let timeout: TimeInterval = 10

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func test_settings_changeDefaults() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)

        app.tabBars.buttons["Settings"].tap()
        let units = app.segmentedControls["settings.units"]
        XCTAssertTrue(units.waitForExistence(timeout: timeout))
        units.buttons["Kilograms"].tap()
        app.steppers["settings.rest"].buttons.element(boundBy: 1).tap()
        XCTAssertTrue(units.buttons["Kilograms"].isSelected)
        attachScreenshot(of: app, named: "9 Settings")
    }
}
