import XCTest

/// Launches the app in UI-testing mode and returns it. The region pairs come first: Foundation reads launch
/// arguments as `-key value` pairs, and they make number texts predictable ("62.5", "1,420 kilograms") on
/// the Czech-region simulators here and on CI alike. Every flag takes an explicit value.
@MainActor
func launch(
    scenario: String = UITestingContract.Scenario.empty,
    store: String = UITestingContract.Store.memory,
    keepData: Bool = false,
    notificationsDenied: Bool = false
) -> XCUIApplication {
    let app = XCUIApplication()
    var arguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    arguments += [UITestingContract.Argument.uiTesting, UITestingContract.Argument.yes]
    arguments += [UITestingContract.Argument.scenario, scenario]
    arguments += [UITestingContract.Argument.store, store]
    if keepData { arguments += [UITestingContract.Argument.keepData, UITestingContract.Argument.yes] }
    if notificationsDenied { arguments += [UITestingContract.Argument.notificationsDenied, UITestingContract.Argument.yes] }
    app.launchArguments = arguments
    app.launch()
    return app
}

extension XCUIApplication {
    /// The "Speed up your typing" introduction on a fresh simulator can cover the keyboard. Best effort: tap
    /// its Continue button if it is there when called (the keyboard is already up), do nothing otherwise. A
    /// plain `exists` check, not a wait: a failed wait makes XCUITest collect debug information every time.
    func dismissKeyboardIntroductionIfPresent() {
        // Waits for the keyboard itself (this wait succeeds, so it collects no debug information) and then
        // looks for the introduction; typing right after the tap, before the keyboard settled, lost characters.
        _ = keyboards.firstMatch.waitForExistence(timeout: defaultTimeout)
        let continueButton = keyboards.buttons["Continue"]
        if continueButton.exists { continueButton.tap() }
    }
}

extension XCUIApplication {
    /// Ends a focused search, which hides the navigation bar on iOS 26+ (its button is "close" there, "Cancel" before).
    func dismissSearch() {
        for name in ["close", "Close", "Cancel", "Cancel Search", "Dismiss Search"] {
            let button = buttons[name]
            if button.exists, button.waitUntilSettledOrPresent(timeout: 3) {
                button.tap()
                return
            }
        }
        // The inline drawer can render the native close button beside the focused field
        // without exposing it as a button in XCTest.
        let search = searchFields.firstMatch
        guard keyboards.firstMatch.exists, search.exists, search.isHittable else {
            XCTFail("No active search to dismiss")
            return
        }
        let trailingSpace = frame.maxX - search.frame.maxX
        guard trailingSpace >= 44 else {
            XCTFail("No room for a search close button beside the field")
            return
        }
        coordinate(withNormalizedOffset: .zero).withOffset(CGVector(
            dx: search.frame.maxX - frame.minX + trailingSpace / 2,
            dy: search.frame.midY - frame.minY
        )).tap()
    }
}

extension XCUIElement {
    /// Taps the + half of an adjustable reps or rest row. The row is one combined accessibility element (adjustable, with
    /// no reachable buttons), so the tap is a coordinate tap on the system stepper inside it.
    func incrementCompactStepper() {
        steppers.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.5)).tap()
    }

    /// Reps and Rest keep one adjustable accessibility element over the two Lime buttons.
    func incrementLimeStepper() {
        coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
    }
}

extension XCUIApplication {
    /// Taps the back button of the pushed screen with this navigation title. The back button is the bar's first
    /// button on every OS version (its identifier and label differ: "BackButton" on iOS 26+, the previous title before).
    func goBack(from title: String) {
        navigationBars[title].buttons.element(boundBy: 0).tap()
    }
}
