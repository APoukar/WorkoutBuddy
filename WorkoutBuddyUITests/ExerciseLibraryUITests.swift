import XCTest

nonisolated final class ExerciseLibraryUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testCreateEditAndArchiveCustomExercise() throws {
        let app = launch()
        app.tabBars.buttons["Settings"].tapSettled()
        app.buttons["Exercises"].tapSettled()
        let library = app.navigationBars["Exercises"]
        XCTAssertTrue(library.waitForExistence(timeout: defaultTimeout))

        library.buttons["Add Exercise"].tapSettled()
        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: defaultTimeout))
        app.dismissKeyboardIntroductionIfPresent()
        let save = app.buttons["Save"]
        XCTAssertFalse(save.isEnabled)

        let exercise = "A Custom Press"
        name.typeSlowly(exercise)
        XCTAssertTrue(save.isEnabled)
        save.tapSettled()

        let row = app.buttons[exercise]
        XCTAssertTrue(row.waitForExistence(timeout: defaultTimeout))
        row.tapSettled()
        let editor = app.navigationBars["Edit Exercise"]
        XCTAssertTrue(editor.waitForExistence(timeout: defaultTimeout))
        XCTAssertEqual(name.value as? String, exercise)
        editor.buttons["Cancel"].tapSettled()
        XCTAssertTrue(editor.waitForNonExistence(timeout: defaultTimeout))
        row.tapSettled()

        let customReps = app.switches["Custom Reps"]
        XCTAssertTrue(customReps.waitForExistence(timeout: defaultTimeout))
        XCTAssertEqual(customReps.value as? String, "0")
        let switchControl = try XCTUnwrap(app.switches.allElementsBoundByIndex.first {
            $0.label.isEmpty && customReps.frame.contains($0.frame)
        })
        switchControl.coordinate(withNormalizedOffset: CGVector(dx: 0.28, dy: 0.5)).tap()

        let reps = app.otherElements["Reps"]
        XCTAssertTrue(reps.waitForExistence(timeout: defaultTimeout))
        reps.incrementLimeStepper()
        XCTAssertTrue(reps.waitUntil("value == '11'"))
        editor.buttons["Save"].tapSettled()
        XCTAssertTrue(editor.waitForNonExistence(timeout: defaultTimeout))
        row.tapSettled()
        XCTAssertTrue(reps.waitForExistence(timeout: defaultTimeout))
        XCTAssertEqual(reps.value as? String, "11")

        let delete = app.buttons["Delete Exercise"]
        for _ in 0..<4 where !delete.isHittable { app.collectionViews.firstMatch.swipeUp() }
        delete.tapSettled()
        let warning = app.alerts["Delete “\(exercise)”?"]
        XCTAssertTrue(warning.waitForExistence(timeout: defaultTimeout))
        XCTAssertTrue(warning.staticTexts["It stays in your history."].exists)
        warning.buttons["Cancel"].tapSettled()
        XCTAssertTrue(editor.exists)
        delete.tapSettled()
        warning.buttons["Delete"].tapSettled()
        XCTAssertTrue(editor.waitForNonExistence(timeout: defaultTimeout))
        XCTAssertTrue(library.waitForExistence(timeout: defaultTimeout))
        XCTAssertFalse(row.exists)
    }

    @MainActor
    func testDuplicateExerciseNameDisablesSave() {
        let app = launch()
        app.tabBars.buttons["Settings"].tapSettled()
        app.buttons["Exercises"].tapSettled()
        app.navigationBars["Exercises"].buttons["Add Exercise"].tapSettled()

        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: defaultTimeout))
        app.dismissKeyboardIntroductionIfPresent()
        name.typeSlowly("bench press")
        let validation = app.staticTexts["An exercise with this name already exists."]
        XCTAssertTrue(validation.waitForExistence(timeout: defaultTimeout))
        XCTAssertFalse(app.buttons["Save"].isEnabled)
    }
}
