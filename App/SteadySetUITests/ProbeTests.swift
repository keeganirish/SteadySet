import XCTest

final class ProbeTests: XCTestCase {
    private let timeout: TimeInterval = 10

    override func setUp() { continueAfterFailure = true }

    @MainActor
    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"] + extra
        app.launch()
        return app
    }

    @MainActor
    private func startEmptyWithBench(_ app: XCUIApplication) {
        openTab("Routines", in: app)
        let start = app.buttons["routines.startEmpty"]
        XCTAssertTrue(start.waitForExistence(timeout: timeout))
        start.tap()
        let add = app.buttons["log.addExercise"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: timeout))
        add.tap()
        let bench = app.buttons.containing(.staticText, identifier: "Barbell Bench Press").firstMatch
        XCTAssertTrue(bench.waitForExistence(timeout: timeout))
        bench.tap()
        XCTAssertTrue(app.buttons["log.set.check"].firstMatch.waitForExistence(timeout: timeout))
    }

    @MainActor
    private func allowNotifications() {
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if allow.waitForExistence(timeout: 5) { allow.tap() }
    }

    @MainActor
    func test_probe_decimalWeight() {
        let app = launch()
        skipSetup(in: app)
        startEmptyWithBench(app)
        let weight = app.textFields.element(boundBy: 0)
        weight.tap()
        weight.typeText("132.5")
        print("PROBE decimal while typing:", weight.value ?? "nil")
        attachScreenshot(of: app, named: "P1 typing")
        let done = app.toolbars.buttons["Done"]
        if done.exists { done.tap() }
        print("PROBE decimal after done:", weight.value ?? "nil")
        XCTAssertEqual(weight.value as? String, "132.5")
    }

    @MainActor
    func test_probe_noteThenFinish() {
        let app = launch()
        skipSetup(in: app)
        startEmptyWithBench(app)
        app.buttons["log.set.check"].firstMatch.tap()
        allowNotifications()
        app.buttons["rest.skip"].tap()
        let note = app.descendants(matching: .any).matching(identifier: "log.note.workout").firstMatch
        note.tap()
        note.typeText("Felt strong")
        app.buttons["log.finish"].tap()
        app.buttons["Save Workout"].tap()
        let recap = app.buttons["recap.done"]
        XCTAssertTrue(recap.waitForExistence(timeout: timeout))
        recap.tap()
        sleep(1)
        openTab("History", in: app)
        app.staticTexts["Barbell Bench Press"].firstMatch.tap()
        let saved = app.descendants(matching: .any).matching(identifier: "log.note.workout").firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: timeout))
        print("PROBE note after finish:", saved.value ?? "nil")
        XCTAssertEqual(saved.value as? String, "Felt strong")
    }

    @MainActor
    private func tour(_ prefix: String, _ extra: [String]) {
        let app = launch(extra)
        skipSetup(in: app)
        attachScreenshot(of: app, named: prefix + "summary")
        startEmptyWithBench(app)
        app.buttons["log.set.check"].firstMatch.tap()
        allowNotifications()
        attachScreenshot(of: app, named: prefix + "workout-rest")
        app.buttons["rest.skip"].tap()
        app.buttons["log.finish"].tap()
        app.buttons["Save Workout"].tap()
        let recap = app.buttons["recap.done"]
        XCTAssertTrue(recap.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: prefix + "recap")
        recap.tap()
        sleep(1)
        openTab("Summary", in: app)
        attachScreenshot(of: app, named: prefix + "summary2")
        app.swipeUp()
        attachScreenshot(of: app, named: prefix + "summary3")
        openTab("Settings", in: app)
        attachScreenshot(of: app, named: prefix + "settings")
    }

    @MainActor
    func test_probe_tour_large() {
        tour("AX-", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
    }

    @MainActor
    func test_probe_tour_dark() {
        tour("DK-", [])
        XCUIDevice.shared.appearance = .light
    }
}
