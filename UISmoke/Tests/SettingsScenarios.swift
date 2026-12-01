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
}
