import XCTest

/// Mindful drinking (spec 11): a drink is met warmly, never with a sad pet,
/// and the app asks what she enjoyed. One scenario per method; see SmokeSupport.swift.
final class MindfulScenarios: SmokeScenario {
    /// A second drink tonight, in a full week: the pet stays happy, asks what
    /// she's enjoying, and glows once she's said.
    func testSecondDrink() {
        launch(seed: .eveningDrink)
        screen("one-drink-tonight", element("home-screen"))
        XCTAssertTrue(element("pet-mood-label").label.contains("happy to see you"), element("pet-mood-label").label)
        element("log-drink-button").tap()
        screen("log-sheet", element("log-drink-sheet"))
        element("drink-kind-wine").tap()
        element("save-drink-button").tap()
        screen("moment", element("drink-moment-prompt-label"))
        XCTAssertTrue(element("drink-moment-prompt-label").label.contains("What are you enjoying"), element("drink-moment-prompt-label").label)
        element("drink-moment-idea-1").tap()
        pause()
        screen("the-company", element("drink-moment-save-button"))
        reveal(element("drink-moment-save-button"))
        element("drink-moment-save-button").tap()
        screen("glowing", element("pet-mood-label"))
        XCTAssertTrue(element("today-status-label").label.hasPrefix("Today: 2.0"), element("today-status-label").label)
        XCTAssertTrue(element("pet-mood-label").label.contains("glowing"), element("pet-mood-label").label)
        element("history-button").tap()
        screen("history", element("history-screen"))
    }

    /// The question she saved last night, answered in the morning.
    func testMorningQuestion() {
        launch(seed: .morningQuestion)
        screen("morning", element("morning-question-card"))
        element("morning-question-answer-button").tap()
        screen("question", element("drink-moment-prompt-label"))
        XCTAssertTrue(element("drink-moment-prompt-label").label.contains("last night"), element("drink-moment-prompt-label").label)
        enter("Sunset on the porch", into: element("drink-moment-answer-field"))
        reveal(element("drink-moment-save-button"))
        element("drink-moment-save-button").tap()
        XCTAssertTrue(element("morning-question-card").waitForNonExistence(timeout: 5), "answered, so the card goes")
        screen("answered", element("pet-mood-label"))
        XCTAssertTrue(element("pet-mood-label").label.contains("glowing"), element("pet-mood-label").label)
    }
}
