import XCTest

/// First-launch setup end to end: answer each question, start the recommended plan, and land on
/// the summary with its first routine due.
final class OnboardingTests: XCTestCase {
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
        tapThrough(
            ["onboarding.start", "onboarding.goal.muscle", "onboarding.experience.new", "onboarding.continue"],
            in: app
        )
        attachScreenshot(of: app, named: "0a Setup – training days")
        tapThrough(
            [
                "onboarding.continue", "onboarding.equipment.fullGym", "onboarding.continue", "onboarding.units.lb",
                "onboarding.plan.start",
            ],
            in: app
        )
        attachScreenshot(of: app, named: "0b Setup – recommended plan")
        tapThrough(["onboarding.plan.start", "dashboard.next.start"], in: app)
        attachScreenshot(of: app, named: "0c Summary – after setup")
        openTab("Routines", showing: app.buttons["routines.new"].firstMatch, in: app)
        XCTAssertTrue(app.staticTexts["Full Body A"].waitForExistence(timeout: timeout))
    }
}
