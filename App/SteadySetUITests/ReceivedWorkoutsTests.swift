import XCTest

/// Opening a friend's link: it waits for setup, shows the workouts, and saves them only on request.
final class ReceivedWorkoutsTests: XCTestCase {
    /// One routine, Push Day on Monday with five exercises, as the app packs it (ADR 0010).
    private let packedPushDay = "AQEIUHVzaCBEYXkCBQEEBgK1ARADBgS1AQIDCAR5EgMMA1scAwoFW6M6-qY"

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func test_sharedLink_openedDuringSetup_showsWorkoutsAfterItAndSavesThem() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        XCTAssertTrue(app.buttons["onboarding.skip"].waitForExistence(timeout: timeout))

        app.open(try sharedLink())
        skipSetup(in: app)

        let save = app.buttons["received.save"]
        XCTAssertTrue(save.waitForExistence(timeout: timeout))
        XCTAssertTrue(app.staticTexts["Barbell Bench Press"].exists)
        attachScreenshot(of: app, named: "Shared workouts")
        save.tap()

        XCTAssertTrue(app.staticTexts["Shared workouts saved"].waitForExistence(timeout: timeout))
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Push Day"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Shared workouts saved")
    }

    @MainActor
    func test_sharedLink_addedToMyWeek_plansTheFriendsDay() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        // Opening a link starts the app again, so setup comes after it.
        app.open(try sharedLink())
        skipSetup(in: app)

        let add = app.buttons["received.add"]
        XCTAssertTrue(add.waitForExistence(timeout: timeout))
        add.tap()
        let save = app.buttons["arrange.save"]
        XCTAssertTrue(save.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "Shared workouts in My Week")
        save.tap()

        let monday = app.buttons["week.day.2"]
        XCTAssertTrue(monday.waitForExistence(timeout: timeout))
        XCTAssertTrue(monday.label.contains("Push Day"))
        attachScreenshot(of: app, named: "My Week with shared workouts")
    }

    private func sharedLink() throws -> URL {
        var link = URLComponents()
        (link.scheme, link.host, link.path) = ("https", "steadyset.github.io", "/workout/")
        link.fragment = packedPushDay
        return try XCTUnwrap(link.url)
    }
}
