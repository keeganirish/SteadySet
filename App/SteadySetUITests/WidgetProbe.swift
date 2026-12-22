import XCTest

final class WidgetProbe: XCTestCase {
    @MainActor private var springboard: XCUIApplication { XCUIApplication(bundleIdentifier: "com.apple.springboard") }

    override func setUp() { continueAfterFailure = false }

    @MainActor
    func test_addWidgets() {
        let name = ProcessInfo.processInfo.environment["WIDGET_APP"] ?? "SteadySet"
        let pages = Int(ProcessInfo.processInfo.environment["WIDGET_PAGES"] ?? "1") ?? 1
        let app = XCUIApplication()
        app.launch()
        if app.buttons["onboarding.skip"].waitForExistence(timeout: 30) { app.buttons["onboarding.skip"].tap() }
        pause(5)
        XCUIDevice.shared.press(.home)
        pause(5)
        for page in 0..<pages { add(name, page: page) }
        XCUIDevice.shared.press(.home)
        pause(10)
        shot("home")
        print("PROBE \(name) done, SpringBoard state \(springboard.state.rawValue)")
    }

    @MainActor
    private func add(_ name: String, page: Int) {
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2)
        pause(2)
        let edit = springboard.buttons["Edit"]
        if edit.waitForExistence(timeout: 10) { edit.tap() }
        let open = springboard.buttons["Add Widget"].firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 30))
        open.tap()
        let search = springboard.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 60))
        search.tap()
        search.typeText(name)
        pause(4)
        let match = NSPredicate(format: "label CONTAINS %@", name)
        let result = springboard.cells.containing(match).firstMatch
        if result.exists { result.tap() } else { springboard.staticTexts[name].firstMatch.tap() }
        pause(4)
        for _ in 0..<page {
            springboard.swipeLeft()
            pause(2)
        }
        shot("gallery \(page)")
        let add = springboard.buttons.matching(NSPredicate(format: "label ENDSWITH 'Add Widget'")).firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 30))
        print("PROBE \(name) page \(page) tapping add: \(add.label)")
        add.tap()
        pause(8)
        print("PROBE \(name) page \(page) after add, SpringBoard state \(springboard.state.rawValue)")
        shot("after \(page)")
        let done = springboard.buttons["Done"]
        if done.waitForExistence(timeout: 10) { done.tap() }
        pause(3)
    }

    @MainActor
    private func pause(_ seconds: TimeInterval) {
        _ = XCTWaiter().wait(for: [XCTestExpectation()], timeout: seconds)
    }

    @MainActor
    private func shot(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }
}
