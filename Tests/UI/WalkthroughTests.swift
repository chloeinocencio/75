import XCTest

/// Taps through the app as a new user. Friends is skipped: it needs a signed build and iCloud.
final class WalkthroughTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func button(containing text: String) -> XCUIElement {
        app.buttons.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func start() {
        let start = app.buttons["Start Easy"]
        XCTAssertTrue(start.waitForExistence(timeout: 30))
        if !start.isEnabled {
            app.swipeUp()
            button(containing: "habit tracker").tap()
        }
        XCTAssertTrue(start.isEnabled)
        if !start.isHittable { app.swipeUp() }
        start.tap()
        XCTAssertTrue(app.navigationBars["Easy"].waitForExistence(timeout: 10))
    }

    func testNewUserJourney() {
        app.launch()
        XCTAssertTrue(app.buttons["Start Easy"].waitForExistence(timeout: 30))
        shot("1-onboarding")
        start()

        let workout = button(containing: "45-Minute Workout")
        XCTAssertTrue(workout.waitForExistence(timeout: 10))
        workout.tap()
        XCTAssertEqual(workout.value as? String, "Done")
        shot("2-today")

        app.tabBars.buttons["Photos"].tap()
        XCTAssertTrue(app.navigationBars["Progress Photos"].waitForExistence(timeout: 5))
        shot("3-photos")
        app.tabBars.buttons["Compare"].tap()
        XCTAssertTrue(app.navigationBars["Before & After"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Today"].tap()

        // Progress survives a relaunch.
        app.terminate()
        app.launch()
        XCTAssertTrue(workout.waitForExistence(timeout: 20))
        XCTAssertEqual(workout.value as? String, "Done")

        // Start a new challenge; the old one is listed under Past challenges.
        app.buttons["Settings"].tap()
        shot("4-settings")
        let new = app.buttons["Start a new challenge"]
        for _ in 0..<6 where !(new.exists && new.isHittable) { app.swipeUp() }
        new.tap()
        let confirm = app.buttons["Start new challenge"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        start()
        app.buttons["Settings"].tap()
        let past = button(containing: "days ·")
        XCTAssertTrue(past.waitForExistence(timeout: 5))
        shot("5-past-challenges")
        past.tap()
        XCTAssertTrue(app.navigationBars["Easy photos"].waitForExistence(timeout: 5))
    }
}
