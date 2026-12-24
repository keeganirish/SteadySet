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
        XCTAssertTrue(app.buttons["onboarding.skip"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "0 Setup – welcome")
        tap(app.buttons["onboarding.skip"], showing: app.staticTexts["dashboard.next.empty"])
        attachScreenshot(of: app, named: "1 Summary – new install")
    }
}

extension XCTestCase {
    private static let longestWait: TimeInterval = 30
    private static let longPress: TimeInterval = 2
    private static let screenChange: TimeInterval = 5

    /// How long to wait for the app to react. CI's Intel Simulator can stall for over 10 seconds.
    var timeout: TimeInterval { Self.longestWait }

    /// Creates a routine with one exercise from the Routines tab.
    @MainActor
    func createRoutine(named name: String, with exerciseName: String = "Barbell Bench Press", in app: XCUIApplication) {
        let nameField = app.textFields["routineEditor.name"]
        tap(app.buttons["routines.new"].firstMatch, showing: nameField)
        enter(name, into: nameField, in: app)

        let exercise = app.buttons.containing(.staticText, identifier: exerciseName).firstMatch
        tap(app.buttons["routineEditor.addExercise"], showing: exercise)
        attachScreenshot(of: app, named: "2 Exercise picker")
        tap(exercise, showing: app.staticTexts[exerciseName])
        closeScreen(with: app.buttons["routineEditor.save"])
    }

    /// Leaves first-launch setup for tests that start from an empty app.
    @MainActor
    func skipSetup(in app: XCUIApplication) {
        // Tab bar queries can match the app's screen twice while setup is fading out.
        closeScreen(with: app.buttons["onboarding.skip"])
    }

    /// The first rest asks for notification permission; the alert belongs to SpringBoard.
    @MainActor
    func allowNotificationsIfAsked() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: timeout) {
            allow.tap()
        }
    }

    /// Taps an element until `condition` holds for `result`. A busy Simulator, or a screen still sliding
    /// in, can lose the first tap.
    @MainActor
    func tap(_ element: XCUIElement, until condition: String, of result: XCUIElement) {
        XCTAssertTrue(becomesTrue("exists == true AND isEnabled == true", of: element), "\(element) isn't ready")
        element.tap()
        if !becomesTrue(condition, of: result) { element.tap() }
        XCTAssertTrue(becomesTrue(condition, of: result), "\(result): \(condition)")
    }

    /// Taps an element that brings up `result`.
    @MainActor
    func tap(_ element: XCUIElement, showing result: XCUIElement) {
        tap(element, until: "exists == true", of: result)
    }

    /// Taps a button that closes its own screen, and waits until that has slid away.
    @MainActor
    func closeScreen(with button: XCUIElement) {
        tap(button, until: "exists == false", of: button)
    }

    /// Taps each button in turn, once the one before has brought it up. The last is only waited for.
    @MainActor
    func tapThrough(_ identifiers: [String], in app: XCUIApplication) {
        for (identifier, next) in zip(identifiers, identifiers.dropFirst()) {
            tap(app.buttons[identifier], showing: app.buttons[next])
        }
    }

    @MainActor
    func becomesTrue(_ condition: String, of element: XCUIElement) -> Bool {
        let met = XCTNSPredicateExpectation(predicate: NSPredicate(format: condition), object: element)
        return XCTWaiter().wait(for: [met], timeout: timeout) == .completed
    }

    /// Switches tabs. iOS 26 can list a tab's button twice, so this takes the first.
    @MainActor
    func openTab(_ title: String, showing result: XCUIElement, in app: XCUIApplication) {
        tap(app.tabBars.buttons[title].firstMatch, showing: result)
    }

    /// Starts the first routine listed. My Week can fill the screen, and the list only builds rows near it.
    @MainActor
    func startFirstRoutine(in app: XCUIApplication) {
        let start = app.buttons["routines.start"].firstMatch
        if !start.waitForExistence(timeout: Self.screenChange) { app.swipeUp() }
        tap(start, showing: app.buttons["log.finish"])
    }

    /// Long-presses an element until its menu shows the item. A busy Simulator can lose the first press.
    @MainActor
    func openMenu(of element: XCUIElement, showing item: XCUIElement) {
        element.press(forDuration: Self.longPress)
        if !item.waitForExistence(timeout: timeout) {
            element.press(forDuration: Self.longPress)
        }
        XCTAssertTrue(item.waitForExistence(timeout: timeout))
    }

    /// Types into a field once the keyboard is up. A tap while the field's screen slides in can be lost.
    @MainActor
    func enter(_ text: String, into field: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(field.waitForExistence(timeout: timeout))
        field.tap()
        if !app.keyboards.firstMatch.waitForExistence(timeout: Self.screenChange) { field.tap() }
        field.typeText(text)
        XCTAssertTrue(becomesTrue("value == '\(text)'", of: field), "\(field) doesn't hold \(text)")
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
