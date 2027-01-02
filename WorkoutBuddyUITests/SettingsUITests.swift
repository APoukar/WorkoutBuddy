import XCTest

nonisolated final class SettingsUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testDefaultsAndAlertsPersistAfterRelaunch() {
        let app = launch()
        openSettings(in: app)
        let reps = app.otherElements["Reps"]
        XCTAssertTrue(reps.waitForExistence(timeout: defaultTimeout))
        reps.incrementLimeStepper()
        XCTAssertTrue(reps.waitUntil("value == '11'"))

        let rest = app.otherElements["Rest"]
        rest.incrementLimeStepper()
        XCTAssertTrue(rest.waitUntil("value == '1 minute, 45 seconds'"))

        let weight = app.textFields["Weight in kilograms"]
        weight.tapSettled()
        app.dismissKeyboardIntroductionIfPresent()
        weight.typeText("137.5")
        let done = app.toolbars.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: defaultTimeout))
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(), "The keyboard did not close")
        XCTAssertTrue(weight.waitUntil("value == '137.5'"))

        app.buttons["Weight Step, 2.5 kg"].tapSettled()
        app.buttons["1 kg"].tapSettled()
        XCTAssertTrue(app.buttons["Weight Step, 1 kg"].waitForExistence(timeout: defaultTimeout))
        app.buttons["Decrease Weight"].tapSettled()
        XCTAssertTrue(weight.waitUntil("value == '136.5'"))
        app.buttons["Increase Weight"].tapSettled()
        XCTAssertTrue(weight.waitUntil("value == '137.5'"))
        app.buttons["Increase Weight"].tapSettled()
        XCTAssertTrue(weight.waitUntil("value == '138.5'"))
        XCTAssertEqual(app.buttons["Increase Weight"].value as? String, "138.5 kilograms")

        app.collectionViews.firstMatch.swipeUp()
        for name in ["Sound", "Haptics"] {
            let toggle = app.switches[name]
            reveal(toggle, in: app)
            XCTAssertEqual(toggle.value as? String, "0")
            // The form exposes both the labelled row and a separate native switch.
            let row = toggle.frame
            let control = app.switches.allElementsBoundByIndex.first { $0.label.isEmpty && row.contains($0.frame) }
            XCTAssertNotNil(control, "Missing native switch for \(name)")
            control?.coordinate(withNormalizedOffset: CGVector(dx: 0.28, dy: 0.5)).tap()
            XCTAssertTrue(toggle.waitUntil("value == '1'"), "\(name) should be on")
        }
        XCTAssertFalse(app.buttons["Open Settings"].exists)

        app.terminate()
        let relaunched = launch(keepData: true)
        openSettings(in: relaunched)
        XCTAssertEqual(relaunched.otherElements["Reps"].value as? String, "11")
        XCTAssertEqual(relaunched.otherElements["Rest"].value as? String, "1 minute, 45 seconds")
        XCTAssertEqual(relaunched.textFields["Weight in kilograms"].value as? String, "138.5")
        XCTAssertTrue(relaunched.buttons["Weight Step, 1 kg"].exists)
        for name in ["Sound", "Haptics"] {
            let toggle = relaunched.switches[name]
            reveal(toggle, in: relaunched)
            XCTAssertEqual(toggle.value as? String, "1")
        }
    }

    @MainActor
    func testDeniedNotificationPermissionShowsSettingsAction() {
        let app = launch(notificationsDenied: true)
        openSettings(in: app)
        reveal(app.buttons["Open Settings"], in: app)
        XCTAssertTrue(app.staticTexts["Notifications are off"].exists)
    }

    @MainActor
    func testExerciseLibraryLinkOpensAndReturnsToSettings() {
        let app = launch()
        openSettings(in: app)
        app.buttons["Exercises"].tapSettled()
        XCTAssertTrue(app.navigationBars["Exercises"].waitForExistence(timeout: defaultTimeout))
        app.goBack(from: "Exercises")
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: defaultTimeout))
    }

    @MainActor
    private func openSettings(in app: XCUIApplication) {
        app.tabButton("Settings").tapSettled()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: defaultTimeout))
    }

    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<4 where !element.isHittable { app.collectionViews.firstMatch.swipeUp() }
        XCTAssertTrue(element.isHittable)
    }
}
