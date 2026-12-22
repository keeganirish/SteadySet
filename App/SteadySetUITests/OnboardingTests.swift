import XCTest

/// First-launch setup end to end: answer each question, start the recommended plan, and land on
/// the summary with its first routine due.
final class OnboardingTests: XCTestCase {
    private let timeout: TimeInterval = 10

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func test_setup_answerQuestionsAndStartPlan_showsRoutines() {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()

        XCTAssertTrue(app.staticTexts["onboarding.safety"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "0 Setup – welcome")
        tap("onboarding.start", in: app)
        tap("onboarding.goal.muscle", in: app)
        tap("onboarding.experience.new", in: app)
        attachScreenshot(of: app, named: "0a Setup – training days")
        tap("onboarding.continue", in: app)
        tap("onboarding.equipment.fullGym", in: app)
        tap("onboarding.continue", in: app)
        tap("onboarding.units.lb", in: app)
        XCTAssertTrue(app.buttons["onboarding.plan.start"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "0b Setup – recommended plan")
        app.buttons["onboarding.plan.start"].tap()

        XCTAssertTrue(app.buttons["dashboard.next.start"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "0c Summary – after setup")
        app.tabBars.buttons["Routines"].tap()
        XCTAssertTrue(app.staticTexts["Full Body A"].waitForExistence(timeout: timeout))
    }

    @MainActor
    private func tap(_ identifier: String, in app: XCUIApplication) {
        let button = app.buttons[identifier]
        XCTAssertTrue(button.waitForExistence(timeout: timeout))
        button.tap()
    }
}
