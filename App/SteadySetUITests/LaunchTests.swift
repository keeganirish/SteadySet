import XCTest

final class LaunchTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    // Also the screenshot CI attaches to every PR, so reviewers without a Mac can see the app.
    @MainActor
    func test_launch_newInstallSkippingSetup_showsEmptySummary() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]

        app.launch()
        XCTAssertTrue(app.buttons["onboarding.skip"].waitForExistence(timeout: 10))
        attachScreenshot(of: app, named: "0 Setup – welcome")
        app.buttons["onboarding.skip"].tap()

        XCTAssertTrue(app.staticTexts["dashboard.next.empty"].waitForExistence(timeout: 10))
        attachScreenshot(of: app, named: "1 Summary – new install")
    }
}

extension XCTestCase {
    private static let setupTimeout: TimeInterval = 10

    /// Leaves first-launch setup for tests that start from an empty app.
    @MainActor
    func skipSetup(in app: XCUIApplication) {
        let skip = app.buttons["onboarding.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: Self.setupTimeout))
        skip.tap()
        // Tab bar queries can match the app's screen twice while setup is fading out.
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: skip)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: Self.setupTimeout), .completed)
    }

    /// Switches tabs. iOS 26 can list a tab's button twice, so this takes the first.
    @MainActor
    func openTab(_ title: String, in app: XCUIApplication) {
        app.tabBars.buttons[title].firstMatch.tap()
    }

    /// Keeps a screenshot in the result bundle; CI exports these as the PR's preview.
    @MainActor
    func attachScreenshot(of app: XCUIApplication, named name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
