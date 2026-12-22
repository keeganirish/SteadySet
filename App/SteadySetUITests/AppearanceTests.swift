import XCTest

/// The light or dark choice in Settings: it reaches sheets and the workout screen, survives a
/// relaunch, and hands control back to the device.
final class AppearanceTests: XCTestCase {
    private enum Shade {
        case light, dark
    }

    private let timeout: TimeInterval = 10
    private let attempts = 20

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func test_settings_appearance_appliesEverywhereAndPersists() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--in-memory-store"]
        app.launch()
        skipSetup(in: app)
        choose("System", in: app)
        let device = try shade(of: app)

        choose("Light", in: app)
        try expect(.light, in: app)
        choose("Dark", in: app)
        try expect(.dark, in: app)
        attachScreenshot(of: app, named: "Dark – Settings")
        app.buttons["settings.training.profile"].tap()
        XCTAssertTrue(app.buttons["onboarding.goal.strength"].waitForExistence(timeout: timeout))
        try expect(.dark, in: app)
        attachScreenshot(of: app, named: "Dark – setup sheet")

        app.terminate()
        app.launch()
        skipSetup(in: app)
        try expect(.dark, in: app)
        attachScreenshot(of: app, named: "Dark – Summary")
        openTab("Routines", in: app)
        app.buttons["routines.startEmpty"].tap()
        XCTAssertTrue(app.buttons["log.addExercise"].firstMatch.waitForExistence(timeout: timeout))
        try expect(.dark, in: app)
        attachScreenshot(of: app, named: "Dark – workout")

        app.terminate()
        app.launch()
        skipSetup(in: app)
        choose("System", in: app)
        try expect(device, in: app)
    }

    @MainActor
    private func choose(_ option: String, in app: XCUIApplication) {
        openTab("Settings", in: app)
        let picker = app.segmentedControls["settings.appearance"]
        XCTAssertTrue(picker.waitForExistence(timeout: timeout))
        picker.buttons[option].tap()
    }

    /// Retries, since the change cross-fades; each screenshot takes a noticeable part of a second.
    @MainActor
    private func expect(_ expected: Shade, in app: XCUIApplication, line: UInt = #line) throws {
        for _ in 0..<attempts where try shade(of: app) == expected { return }
        XCTFail("The screen isn't \(expected)", line: line)
    }

    /// Whether the screen is mostly light or dark, from its average brightness.
    @MainActor
    private func shade(of app: XCUIApplication) throws -> Shade {
        let image = try XCTUnwrap(app.screenshot().image.cgImage)
        let side = 32
        var pixels = [UInt8](repeating: 0, count: side * side)
        try pixels.withUnsafeMutableBytes { buffer in
            let context = try XCTUnwrap(
                CGContext(
                    data: buffer.baseAddress,
                    width: side,
                    height: side,
                    bitsPerComponent: 8,
                    bytesPerRow: side,
                    space: CGColorSpaceCreateDeviceGray(),
                    bitmapInfo: CGImageAlphaInfo.none.rawValue
                )
            )
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        }
        let average = pixels.map(Int.init).reduce(0, +) / pixels.count
        return average > Int(UInt8.max) / 2 ? .light : .dark
    }
}
