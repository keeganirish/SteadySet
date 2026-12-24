import XCTest

/// Captures the App Store screenshots from the real app, filled with sample training.
final class AppStoreScreenshots: XCTestCase {
    private let patience: TimeInterval = 60
    private static let seedPath = "/tmp/arlis-seed.json"
    private static let outputRoot = "/tmp/arlis-shots"

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func test_1_browse() throws {
        let app = launch(inMemory: true, seeded: true)
        XCTAssertTrue(app.buttons["dashboard.next.start"].waitForExistence(timeout: patience))
        try capture("summary")
        openTab("Routines", in: app)
        XCTAssertTrue(app.staticTexts["Push Day"].firstMatch.waitForExistence(timeout: patience))
        try capture("routines")
        tap(app.buttons["routines.share"].firstMatch)
        XCTAssertTrue(app.buttons["share.copy"].firstMatch.waitForExistence(timeout: patience))
        try capture("share")
        tap(app.buttons["share.done"].firstMatch)
        waitUntilGone(app.buttons["share.copy"].firstMatch)
        openTab("History", in: app)
        XCTAssertTrue(app.staticTexts["Push Day"].firstMatch.waitForExistence(timeout: patience))
        try capture("history")
        app.buttons["history.calendar.toggle"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["history.calendar"].waitForExistence(timeout: patience))
        try capture("calendar")
        app.buttons["history.calendar.toggle"].tap()
        app.staticTexts["Push Day"].firstMatch.tap()
        let progress = app.buttons["progress.open"].firstMatch
        XCTAssertTrue(progress.waitForExistence(timeout: patience))
        progress.tap()
        XCTAssertTrue(app.descendants(matching: .any)["progress.chart"].waitForExistence(timeout: patience))
        app.buttons["Top Set"].tap()
        try capture("progress")
    }

    @MainActor
    func test_2_workout() throws {
        let app = launch(inMemory: true, seeded: true)
        tap(app.buttons["dashboard.next.start"])
        let apply = app.buttons["log.increase.apply"].firstMatch
        XCTAssertTrue(apply.waitForExistence(timeout: patience))
        try capture("increase")
        apply.tap()
        let checks = app.buttons.matching(identifier: "log.set.check")
        checks.element(boundBy: 0).tap()
        allowIfAsked()
        checks.element(boundBy: 1).tap()
        try capture("logging")
        checkOffEverySet(in: app)
        tap(app.buttons["log.finish"])
        tap(app.buttons["Save Workout"])
        XCTAssertTrue(app.buttons["recap.done"].waitForExistence(timeout: patience))
        try capture("recap")
    }

    @MainActor
    func test_3_setup() throws {
        let app = launch(inMemory: true, seeded: false)
        tap(app.buttons["onboarding.start"])
        tap(app.buttons["onboarding.goal.muscle"])
        tap(app.buttons["onboarding.experience.experienced"])
        tap(app.buttons["onboarding.continue"])
        tap(app.buttons["onboarding.equipment.fullGym"])
        tap(app.buttons["onboarding.continue"])
        tap(app.buttons["onboarding.units.lb"])
        XCTAssertTrue(app.buttons["onboarding.plan.start"].waitForExistence(timeout: patience))
        try capture("plan")
    }

    @MainActor
    func test_4_privacy() throws {
        let app = launch(inMemory: true, seeded: true)
        XCTAssertTrue(app.buttons["dashboard.next.start"].waitForExistence(timeout: patience))
        openTab("Settings", in: app)
        XCTAssertTrue(app.segmentedControls["settings.units"].waitForExistence(timeout: patience))
        let privacy = app.buttons["settings.privacy"]
        for _ in 0..<5 where !(privacy.exists && privacy.isHittable) { app.swipeUp() }
        tap(privacy)
        XCTAssertTrue(app.staticTexts["Stays on This iPhone"].waitForExistence(timeout: patience))
        try capture("privacy")
    }

    /// Widgets read the App Group, which the in-memory store never writes, so this uses the real store.
    @MainActor
    func test_5_widgets() throws {
        let app = launch(inMemory: false, seeded: true)
        XCTAssertTrue(app.buttons["dashboard.next.start"].waitForExistence(timeout: patience))
        XCUIDevice.shared.press(.home)
        pause(3)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for page in 0..<2 {
            try addWidget(page: page, in: springboard)
        }
        XCUIDevice.shared.press(.home)
        pause(4)
        try capture("widgets")
    }

    @MainActor
    func test_6_liveActivity() throws {
        let app = launch(inMemory: false, seeded: true)
        if app.buttons["dashboard.next.start"].waitForExistence(timeout: patience) {
            app.buttons["dashboard.next.start"].tap()
        }
        tap(app.buttons.matching(identifier: "log.set.check").firstMatch)
        allowIfAsked()
        XCTAssertTrue(app.buttons["rest.skip"].waitForExistence(timeout: patience))
        try capture("debug-live-app")
        XCUIDevice.shared.press(.home)
        pause(5)
        try capture("island")
        let lock = NSSelectorFromString("pressLockButton")
        guard XCUIDevice.shared.responds(to: lock) else { return }
        XCUIDevice.shared.perform(lock)
        pause(2)
        XCUIDevice.shared.press(.home)
        pause(2)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for title in ["Always Allow", "Allow"] where springboard.buttons[title].exists {
            springboard.buttons[title].tap()
            pause(1)
        }
        try capture("lockscreen")
    }

    /// Not for the store: checks the rest bar at the largest accessibility text size.
    @MainActor
    func test_7_largestText() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "--in-memory-store", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ]
        app.launchEnvironment = ["SCREENSHOT_SEED": Self.seedPath]
        app.launch()
        tap(app.buttons["dashboard.next.start"])
        let check = app.buttons.matching(identifier: "log.set.check").firstMatch
        for _ in 0..<5 where !(check.exists && check.isHittable) { app.swipeUp() }
        tap(check)
        allowIfAsked()
        XCTAssertTrue(app.buttons["rest.skip"].waitForExistence(timeout: patience))
        try capture("largest-text-rest")
    }

    @MainActor
    func test_8_moreScreens() throws {
        let app = launch(inMemory: true, seeded: false)
        XCTAssertTrue(app.buttons["onboarding.start"].waitForExistence(timeout: patience))
        try capture("welcome")
        tap(app.buttons["onboarding.start"])
        XCTAssertTrue(app.buttons["onboarding.goal.muscle"].waitForExistence(timeout: patience))
        try capture("goal")
        app.terminate()
        let again = launch(inMemory: true, seeded: true)
        XCTAssertTrue(again.buttons["dashboard.next.start"].waitForExistence(timeout: patience))
        again.swipeUp()
        try capture("summary-bottom")
        openTab("Settings", in: again)
        XCTAssertTrue(again.segmentedControls["settings.units"].waitForExistence(timeout: patience))
        try capture("settings")
        openTab("Routines", in: again)
        again.swipeUp()
        try capture("routines-bottom")
    }

    @MainActor
    func test_9_largestBrowse() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "--in-memory-store", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ]
        app.launchEnvironment = ["SCREENSHOT_SEED": Self.seedPath]
        for _ in 0..<4 {
            app.launch()
            if app.buttons["dashboard.next.start"].waitForExistence(timeout: 60) { break }
            try capture("largest-debug")
            app.terminate()
        }
        allowIfAsked()
        try capture("largest-summary")
        app.swipeUp()
        try capture("largest-summary-2")
        app.swipeUp()
        try capture("largest-summary-3")
        openTab("Routines", in: app)
        try capture("largest-routines")
        openTab("History", in: app)
        try capture("largest-history")
    }

    // MARK: Steps

    @MainActor
    private func openTab(_ title: String, in app: XCUIApplication) {
        let tab = app.tabBars.buttons[title].firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: patience))
        tab.tap()
        pause(1)
    }

    @MainActor
    private func waitUntilGone(_ element: XCUIElement) {
        _ = element.waitForNonExistence(timeout: patience)
    }

    @MainActor
    private func launch(inMemory: Bool, seeded: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        if inMemory { app.launchArguments = ["--in-memory-store"] }
        if seeded { app.launchEnvironment = ["SCREENSHOT_SEED": Self.seedPath] }
        app.launch()
        return app
    }

    @MainActor
    private func tap(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: patience))
        element.tap()
    }

    @MainActor
    private func checkOffEverySet(in app: XCUIApplication) {
        let open = app.buttons.matching(NSPredicate(format: "identifier == 'log.set.check' AND value == 'Not done'"))
        for _ in 0..<40 {
            let next = open.allElementsBoundByIndex.first { $0.isHittable }
            if let next {
                next.tap()
            } else {
                let before = app.buttons.matching(identifier: "log.set.check").count
                app.swipeUp()
                pause(1)
                if before == 0 || !open.firstMatch.exists { return }
            }
        }
    }

    @MainActor
    private func allowIfAsked() {
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if allow.waitForExistence(timeout: 5) { allow.tap() }
        pause(1)
    }

    /// Adds the widget at `page` of Arlis's gallery entry to the Home Screen.
    @MainActor
    private func addWidget(page: Int, in springboard: XCUIApplication) throws {
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2)
        pause(1)
        let edit = springboard.buttons["Edit"]
        if edit.waitForExistence(timeout: 5) { edit.tap() }
        try capture("debug-widget-\(page)-edit")
        tap(springboard.buttons["Add Widget"].firstMatch)
        let search = springboard.searchFields.firstMatch
        tap(search)
        search.typeText("Arlis")
        pause(2)
        try capture("debug-widget-\(page)-search")
        try record(springboard.debugDescription, as: "debug-widget-\(page)-search")
        let result = springboard.cells.containing(NSPredicate(format: "label CONTAINS 'Arlis'")).firstMatch
        if result.exists { result.tap() } else { springboard.staticTexts["Arlis"].firstMatch.tap() }
        pause(2)
        for _ in 0..<page {
            springboard.swipeLeft()
            pause(1)
        }
        try capture("debug-widget-\(page)-gallery")
        try record(springboard.debugDescription, as: "debug-widget-\(page)-gallery")
        let add = springboard.buttons.matching(NSPredicate(format: "label ENDSWITH ' Add Widget'")).firstMatch
        tap(add)
        pause(2)
        let done = springboard.buttons["Done"]
        if done.exists { done.tap() }
        pause(1)
    }

    @MainActor
    private func pause(_ seconds: TimeInterval) {
        _ = XCTWaiter().wait(for: [XCTestExpectation()], timeout: seconds)
    }

    @MainActor
    private func capture(_ name: String) throws {
        pause(1.5)
        try write(XCUIScreen.main.screenshot().pngRepresentation, to: "\(name).png")
    }

    private func record(_ text: String, as name: String) throws {
        try write(Data(text.utf8), to: "\(name).txt")
    }

    private func write(_ data: Data, to file: String) throws {
        let device = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? "unknown"
        let folder = URL(fileURLWithPath: Self.outputRoot)
            .appendingPathComponent(device.replacingOccurrences(of: " ", with: "-"))
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try data.write(to: folder.appendingPathComponent(file))
    }
}
