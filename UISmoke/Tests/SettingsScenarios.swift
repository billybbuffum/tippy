import XCTest

/// Settings. One scenario per method; see SmokeSupport.swift.
final class SettingsScenarios: SmokeScenario {
    /// Every section of Settings, top to bottom.
    func testSettingsTour() {
        launch(seed: .default)
        screen("home", element("home-screen"))
        element("settings-button").tap()
        screen("settings", element("settings-sheet"))
        XCTAssertTrue(element("weekly-goal-stepper").exists)
        reveal(element("build-number-label"))
        screen("settings-bottom", element("build-number-label"))
        element("settings-done-button").tap()
        screen("home-again", element("home-screen"))
    }

    /// The hidden tester section: seven taps on the build number, then 100
    /// test coins, which show on the coin badge.
    func testTesterCoins() {
        launch(seed: .default)
        screen("home", element("home-screen"))
        XCTAssertEqual(element("coin-balance-label").label, "0 coins")
        element("settings-button").tap()
        screen("settings", element("settings-sheet"))
        reveal(element("build-number-label"))
        for _ in 0..<7 { element("build-number-label").tap() }
        reveal(element("tester-coins-button"))
        screen("tester-section", element("tester-coins-button"))
        element("tester-coins-button").tap()
        XCTAssertEqual(element("tester-coins-label").label, "Test coins so far: 100")
        element("settings-done-button").tap()
        screen("home-with-coins", element("coin-balance-label"))
        XCTAssertEqual(element("coin-balance-label").label, "100 coins")
    }

    /// The Smoke tests screen (spec 14), on demo mode's two sample runs: the
    /// list, a failing run with why and its recording, then a green one with
    /// its feature demo.
    func testSmokeTests() {
        launch(seed: .default)
        screen("home", element("home-screen"))
        element("settings-button").tap()
        screen("settings", element("settings-sheet"))
        reveal(element("smoke-tests-button"))
        element("smoke-tests-button").tap()
        screen("runs", element("smoke-run-31-row"))
        XCTAssertEqual(element("smoke-run-31-row").value as? String, "green")
        XCTAssertEqual(element("smoke-run-32-row").value as? String, "failing")
        element("smoke-run-32-row").tap()
        screen("failing-run", element("smoke-scenario-wander-map-failure"))
        XCTAssertTrue(element("smoke-run-summary-label").label.contains("2 of 3 passed, 1 failed"),
                      element("smoke-run-summary-label").label)
        element("smoke-scenario-wander-map-row").tap()
        screen("recording", element("smoke-clip-wander-map"))
        goBack(from: "#32")
        element("smoke-run-31-row").tap()
        screen("green-run", element("smoke-clip-spot-a-sighting"))
        let loaded = NSPredicate(format: "value == %@", "loaded")
        expectation(for: loaded, evaluatedWith: element("smoke-clip-spot-a-sighting"))
        waitForExpectations(timeout: 5)
        XCTAssertTrue(element("smoke-run-summary-label").label.contains("3 of 3 passed"))
        goBack(from: "#31")
        screen("runs-again", element("smoke-run-31-row"))
        element("smoke-tests-done-button").tap()
        screen("settings-again", element("settings-sheet"))
    }
}
