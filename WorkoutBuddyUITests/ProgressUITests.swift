import XCTest

nonisolated final class ProgressUITests: XCTestCase {
    private typealias Progress = UITestingContract.Progress

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testNewRecordsSurviveSaveAndOpenFromHistory() throws {
        try skipNearMidnight()
        let app = launch(scenario: UITestingContract.Scenario.records)
        app.assertSummary(title: UITestingContract.Spoken.workoutComplete)
        for label in [Progress.newRecords] + Progress.summaryRows {
            assertListLabel(label, in: app)
        }
        app.summarySave.tapSettled()
        app.assertNoSessionLayer()

        app.openHistoryTab()
        app.waitForDayCell(.now, enabled: true).tapSettled()
        app.dayListRows.element(boundBy: 2).tapSettled()
        app.assertDetail()
        assertListLabel(Progress.recordSet, in: app)
        let link = app.buttons[UITestingContract.Identifier.historyShowProgress(section: 0)]
        XCTAssertTrue(link.waitForExistence(timeout: defaultTimeout))
        XCTAssertEqual(link.label, Progress.showBench)
        for label in [Progress.recordsAchieved] + Progress.summaryRows {
            assertListLabel(label, in: app)
        }

        // The list may have scrolled past the first exercise while checking the records.
        scrollToBenchProgress(link, in: app)
        link.tapSettled()
        XCTAssertTrue(app.navigationBars[Progress.bench].waitForExistence(timeout: defaultTimeout))
        assertListLabel(Progress.weightRecord(on: .now), in: app)

        app.goBack(from: Progress.bench)
        app.assertDetail()
        app.deleteSessionFromDetail(day: .now)
        app.dayListRows.element(boundBy: 1).tapSettled()
        app.assertDetail()
        let list = app.collectionViews.firstMatch
        for _ in 0..<4 { list.swipeUp() }
        XCTAssertFalse(listLabel(Progress.recordsAchieved, in: app).exists)
        for label in Progress.summaryRows {
            XCTAssertFalse(listLabel(label, in: app).exists)
        }

        scrollToBenchProgress(link, in: app)
        link.tapSettled()
        XCTAssertTrue(app.navigationBars[Progress.bench].waitForExistence(timeout: defaultTimeout))
        assertListLabel(Progress.weightRecord(on: UITestingContract.History.previousMonthFifteenth(now: .now), kg: 65),
                        in: app)
    }

    @MainActor
    func testArchivedBodyweightExerciseKeepsItsHistory() {
        let app = launch(scenario: UITestingContract.Scenario.progress)
        app.tabBars.buttons[Progress.tab].tapSettled()
        let archived = app.collectionViews.buttons[Progress.archived]
        XCTAssertTrue(archived.waitForExistence(timeout: defaultTimeout))
        XCTAssertTrue((archived.value as? String)?.hasPrefix("Archived") == true)
        archived.tapSettled()
        XCTAssertTrue(app.staticTexts["No workouts in this period"].waitForExistence(timeout: defaultTimeout))
        app.segmentedControls.buttons["All"].tapSettled()
        XCTAssertTrue(app.staticTexts["1 workout"].waitForExistence(timeout: defaultTimeout))
        assertListLabel("Max weight", in: app)
        assertListLabel("Total volume", in: app)
        assertListLabel("Estimated one-rep max", in: app)
        assertListLabel("heaviest weight, No record yet", in: app)
    }

    @MainActor
    func testSearchAndChangeBenchPressRange() throws {
        try skipNearMidnight()
        let app = launch(scenario: UITestingContract.Scenario.records)
        app.assertSummary(title: UITestingContract.Spoken.workoutComplete)
        app.summarySave.tapSettled()
        app.assertNoSessionLayer()
        app.tabBars.buttons[Progress.tab].tapSettled()
        let overhead = app.collectionViews.buttons[Progress.overhead]
        XCTAssertTrue(overhead.waitForExistence(timeout: defaultTimeout))
        let search = app.searchFields.firstMatch
        if !search.waitForExistence(timeout: 3) { app.swipeDown() }
        search.tapSettled()
        app.dismissKeyboardIntroductionIfPresent()
        search.typeSlowly("Bench")
        XCTAssertTrue(overhead.waitForNonExistence())
        let beforeOpening = Date.now
        app.collectionViews.buttons[Progress.bench].tapSettled()

        let ranges = app.segmentedControls.buttons
        XCTAssertTrue(ranges["3M"].waitForExistence(timeout: defaultTimeout))
        XCTAssertTrue(ranges["3M"].isSelected)
        assertWorkoutCount(in: app, since: beforeOpening, months: 3)

        // Probe Swift Charts accessibility separately. The range assertion uses the visible summary.
        let point = app.descendants(matching: .any).matching(NSPredicate(
            format: "label == %@ AND value == %@", Progress.shortDate(Progress.olderSession(now: .now)),
            "55 kilograms")).firstMatch
        let readable = point.exists
        XCTContext.runActivity(named: "Older max weight point readable by XCUITest: \(readable)") { _ in }

        for months in [1, 3] {
            let beforeTap = Date.now
            ranges["\(months)M"].tapSettled()
            assertWorkoutCount(in: app, since: beforeTap, months: months)
        }
    }

    @MainActor
    func testProgressEmptyState() {
        let app = launch()
        app.tabBars.buttons[Progress.tab].tapSettled()
        XCTAssertTrue(app.staticTexts["No progress yet"].waitForExistence(timeout: defaultTimeout))
    }

    @MainActor
    func testProgressSearchWithNoMatches() {
        let app = launch(scenario: UITestingContract.Scenario.progress)
        app.tabBars.buttons[Progress.tab].tapSettled()
        let archived = app.collectionViews.buttons[Progress.archived]
        XCTAssertTrue(archived.waitForExistence(timeout: defaultTimeout))
        XCTAssertTrue((archived.value as? String)?.contains("Last done") == true)

        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: defaultTimeout))
        search.tapSettled()
        app.dismissKeyboardIntroductionIfPresent()
        search.typeSlowly("zzzz")
        XCTAssertTrue(app.staticTexts["No Results for “zzzz”"].waitForExistence(timeout: defaultTimeout))
        XCTAssertFalse(archived.exists)
    }

    @MainActor
    private func scrollToBenchProgress(_ link: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<4 where !link.isHittable { app.collectionViews.firstMatch.swipeDown() }
        XCTAssertTrue(link.isHittable, "Show Bench Press progress should be reachable")
    }

    @MainActor
    private func listLabel(_ label: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    /// Lists build rows lazily. Match by label across both text and combined accessibility elements.
    @MainActor
    private func assertListLabel(_ label: String, in app: XCUIApplication) {
        let row = listLabel(label, in: app)
        for _ in 0..<4 where !row.exists { app.collectionViews.firstMatch.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: defaultTimeout), "Missing \(label)")
    }

    /// The previous month's 15th isn't always in 1M. Just after midnight, today's second and third
    /// starts are still in the future. Allow either count if navigation crosses 00:30 or 00:40.
    @MainActor
    private func assertWorkoutCount(in app: XCUIApplication, since before: Date, months: Int) {
        let calendar = UITestingContract.History.testCalendar
        let fifteenth = UITestingContract.History.previousMonthFifteenth(now: before)
        let previousMonth = calendar.date(byAdding: .month, value: -1, to: before)!
        let olderCount = months == 3 ? 2 : (fifteenth >= calendar.startOfDay(for: previousMonth) ? 1 : 0)
        func count(at date: Date) -> Int {
            let elapsed = date.timeIntervalSince(calendar.startOfDay(for: date))
            return olderCount + [0.0, 1800, 2400].filter { $0 <= elapsed }.count
        }
        let labels = (count(at: before)...count(at: .now)).map { $0 == 1 ? "1 workout" : "\($0) workouts" }
        let summary = app.staticTexts.matching(NSPredicate(format: "label IN %@", labels)).firstMatch
        XCTAssertTrue(summary.waitForExistence(timeout: defaultTimeout), "Expected \(labels) in \(months)M")
    }
}
