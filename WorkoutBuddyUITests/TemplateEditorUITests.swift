import XCTest

/// Workout template creation and editing, and a check that settings are isolated per launch.
/// `nonisolated` because `XCTestCase`'s initializers and `setUp` are; the tests drive `XCUIApplication`,
/// which is main-actor API, so they are `@MainActor`.
nonisolated final class TemplateEditorUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testCreateWorkoutAndSeeItInTheList() {
        let app = launch()
        app.buttons[UITestingContract.addWorkoutButton].tapSettled()

        XCTAssertFalse(app.buttons["Save"].isEnabled)
        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: defaultTimeout))
        name.tapSettled()
        app.dismissKeyboardIntroductionIfPresent()
        name.typeSlowly("Smoke Test")

        app.buttons["Add Exercise"].tapSettled()
        let search = app.searchFields.firstMatch
        if !search.waitForExistence(timeout: 2) {
            // On iOS 18 the search field starts hidden above the list until it is pulled down.
            app.swipeDown()
        }
        XCTAssertTrue(search.waitForExistence(timeout: defaultTimeout))
        search.tapSettled()
        app.dismissKeyboardIntroductionIfPresent()
        search.typeSlowly("Bench")
        let benchPress = app.buttons["Bench Press"]
        XCTAssertTrue(benchPress.waitForExistence(timeout: defaultTimeout))
        benchPress.tapSettled()
        XCTAssertTrue(app.buttons["Bench Press, Added"].waitForExistence(timeout: defaultTimeout))
        app.dismissSearch()
        app.goBack(from: "Add Exercise")

        let row = app.buttons["Bench Press"]
        XCTAssertTrue(row.waitForExistence(timeout: defaultTimeout))
        row.tapSettled()
        let reps = app.otherElements["Reps"]
        XCTAssertTrue(reps.waitForExistence(timeout: defaultTimeout))
        XCTAssertEqual(reps.value as? String, "10")
        reps.incrementLimeStepper()
        XCTAssertTrue(reps.waitUntil("value == '11'"), "reps value: \(String(describing: reps.value))")

        XCTAssertFalse(app.buttons["Delete Set 1"].exists)
        app.goBack(from: "Bench Press")
        app.buttons["Save"].tapSettled()

        let listRow = app.buttons["Smoke Test"]
        XCTAssertTrue(listRow.waitForExistence(timeout: defaultTimeout))
        listRow.tapSettled()
        let start = app.buttons["Start Workout"]
        XCTAssertTrue(start.waitForExistence(timeout: defaultTimeout))
        XCTAssertTrue(start.isEnabled)
        XCTAssertTrue(app.descendants(matching: .any).matching(
            NSPredicate(format: "label BEGINSWITH %@", "Set 1, 11 reps")).firstMatch.exists)
    }

    @MainActor
    func testScrollToLongWorkoutName() {
        let app = launch(scenario: UITestingContract.Scenario.workoutList)
        let first = app.buttons[UITestingContract.Workout.longRests]
        XCTAssertTrue(first.waitForExistence(timeout: defaultTimeout))
        XCTAssertEqual(first.value as? String, "2 exercises, Not done yet")

        let last = app.buttons[UITestingContract.Workout.longName]
        XCTAssertFalse(last.exists && last.isHittable, "The long workout must start offscreen")
        for _ in 0..<5 {
            if last.exists && last.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(last.exists && last.isHittable, "Scrolling should reveal the long workout")
        last.tapSettled()
        XCTAssertTrue(app.buttons["Start Workout"].waitForExistence(timeout: defaultTimeout))
        let heading = app.collectionViews.staticTexts[UITestingContract.Workout.longName]
        XCTAssertTrue(heading.waitForExistence(timeout: defaultTimeout))
        XCTAssertTrue(heading.isHittable)
    }

    @MainActor
    func testDiscardInvalidNameThenReorderAndSaveBodyweightSet() {
        let app = launch(scenario: UITestingContract.Scenario.templates)
        let workout = UITestingContract.Workout.longRests
        app.buttons[workout].tapSettled()
        XCTAssertTrue(app.buttons["Start Workout"].waitForExistence(timeout: defaultTimeout))
        app.navigationBars[workout].buttons["Edit"].tapSettled()

        let delete = app.buttons["Delete Workout"]
        XCTAssertTrue(delete.waitForExistence(timeout: defaultTimeout))
        XCTAssertLessThan(app.frame.maxY - delete.frame.maxY, 100, "Delete Workout should sit near the bottom edge")
        delete.tapSettled()
        let deleteAlert = app.alerts["Delete “\(workout)”?"]
        XCTAssertTrue(deleteAlert.waitForExistence(timeout: defaultTimeout))
        deleteAlert.buttons["Cancel"].tapSettled()
        XCTAssertTrue(deleteAlert.waitForNonExistence())

        let name = app.textFields["Name"]
        name.tapSettled()
        app.dismissKeyboardIntroductionIfPresent()
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: workout.count))
        XCTAssertTrue(app.staticTexts["Enter a name."].waitForExistence(timeout: defaultTimeout))
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        app.buttons["Cancel"].tapSettled()
        app.buttons["Discard Changes"].tapSettled()

        XCTAssertTrue(app.collectionViews.staticTexts[workout].waitForExistence(timeout: defaultTimeout))
        app.navigationBars[workout].buttons["Edit"].tapSettled()
        XCTAssertEqual(name.value as? String, workout)
        let press = app.buttons["Overhead Press"]
        press.tapSettled()
        let weight = app.textFields["Weight in kilograms"]
        weight.tapSettled()
        app.dismissKeyboardIntroductionIfPresent()
        weight.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 2) + "0")
        app.toolbars.buttons["Done"].tapSettled()
        XCTAssertFalse(app.buttons["Delete Set 1"].exists)
        app.goBack(from: "Overhead Press")

        let editExercises = app.buttons[UITestingContract.Identifier.workoutReorderExercises]
        editExercises.tapSettled()
        let reorder = app.buttons["Reorder Overhead Press"]
        XCTAssertTrue(reorder.waitForExistence(timeout: defaultTimeout))
        let firstExercise = app.buttons["Reorder Bench Press"]
            .coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: -0.25))
        reorder.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.3, thenDragTo: firstExercise, withVelocity: .slow, thenHoldForDuration: 0.5)
        editExercises.tapSettled()
        app.buttons["Save"].tapSettled()

        let bodyweight = app.descendants(matching: .any).matching(
            NSPredicate(format: "label BEGINSWITH %@", "Set 1, 8 reps, bodyweight")).firstMatch
        XCTAssertTrue(bodyweight.waitForExistence(timeout: defaultTimeout))
        app.buttons["Start Workout"].tapSettled()
        app.assertSetScreen(
            exercise: "Overhead Press", position: UITestingContract.Spoken.position(exercise: 1, of: 2, set: 1, of: 1))
    }

    @MainActor
    func testReselectReturnsToWorkoutList() {
        let app = launch(scenario: UITestingContract.Scenario.templates)
        let workout = UITestingContract.Workout.longRests
        app.buttons[workout].tapSettled()
        let detail = app.navigationBars[workout]
        XCTAssertTrue(detail.waitForExistence(timeout: defaultTimeout))
        app.tabButton("History").tapSettled()
        app.tabButton("Workouts").tapSettled()
        XCTAssertTrue(detail.waitForExistence(timeout: defaultTimeout))
        app.tabButton("Workouts").tapSettled()
        XCTAssertTrue(detail.waitForNonExistence())
        XCTAssertTrue(app.buttons[workout].waitForExistence(timeout: defaultTimeout))
    }

    @MainActor
    func testSettingsAreIsolatedPerLaunch() {
        var app = launch()
        app.tabButton("Settings").tapSettled()
        var reps = app.otherElements["Reps"]
        XCTAssertTrue(reps.waitForExistence(timeout: defaultTimeout))
        XCTAssertEqual(reps.value as? String, "10")
        reps.incrementLimeStepper()
        XCTAssertTrue(reps.waitUntil("value == '11'"), "reps value: \(String(describing: reps.value))")

        app.terminate()
        app = launch()
        app.tabButton("Settings").tapSettled()
        reps = app.otherElements["Reps"]
        XCTAssertTrue(reps.waitForExistence(timeout: defaultTimeout))
        XCTAssertEqual(reps.value as? String, "10", "the settings suite must be cleared at launch")
    }
}
