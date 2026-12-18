import XCTest

final class LaunchTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    // Also the screenshot CI attaches to every PR, so reviewers without a Mac can see the app.
    @MainActor
    func test_launch_newInstall_showsSummary() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]

        app.launch()

        XCTAssertTrue(app.staticTexts["dashboard.next.empty"].waitForExistence(timeout: 10))
        attachScreenshot(of: app, named: "1 Summary – new install")
    }
}

extension XCTestCase {
    /// Keeps a screenshot in the result bundle; CI exports these as the PR's preview.
    @MainActor
    func attachScreenshot(of app: XCUIApplication, named name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
