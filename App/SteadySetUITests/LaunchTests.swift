import XCTest

final class LaunchTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    // Also the screenshot CI attaches to every PR, so reviewers without a Mac can see the app.
    @MainActor
    func test_launch_newInstall_showsEmptyHistory() {
        let app = XCUIApplication()

        app.launch()

        XCTAssertTrue(app.descendants(matching: .any)["history.empty"].firstMatch.waitForExistence(timeout: 10))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Launch – empty history"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
