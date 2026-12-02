import XCTest
@testable import TippyModeration

/// Mindful moments with drinks (spec 11).
final class DrinkNoteTests: XCTestCase {
    let wednesday = LocalDate("2026-11-18")!
    let thursday = LocalDate("2026-11-19")!
    let evening = Date(timeIntervalSince1970: 1_763_600_000)

    func wine(on day: LocalDate) -> DrinkEntry {
        DrinkEntry(day: day, loggedAt: evening, kind: .wine, amount: 5, unit: .fluidOunce, abvPercent: 12)
    }

    func makeJournal(with entries: DrinkEntry...) throws -> Journal {
        var journal = Journal()
        for entry in entries { try journal.log(entry, today: thursday) }
        return journal
    }

    func testNotingWhatSheEnjoyedIsAMindfulMoment() throws {
        let drink = wine(on: thursday)
        var journal = try makeJournal(with: drink)
        XCTAssertFalse(journal.tookMindfulMoment(on: thursday))
        try journal.noteEnjoyment(of: drink.id, answer: "  The sunset with Sam ", at: evening, today: thursday)
        XCTAssertEqual(journal.note(for: drink.id)?.answer, "The sunset with Sam")
        XCTAssertTrue(journal.tookMindfulMoment(on: thursday))
    }

    func testEmptyAnswersAndUnknownDrinksAreRefused() throws {
        let drink = wine(on: thursday)
        var journal = try makeJournal(with: drink)
        XCTAssertThrowsError(try journal.noteEnjoyment(of: drink.id, answer: "  ", at: evening, today: thursday)) {
            XCTAssertEqual($0 as? Journal.Problem, .emptyAnswer)
        }
        XCTAssertThrowsError(try journal.noteEnjoyment(of: UUID(), answer: "Hm", at: evening, today: thursday)) {
            XCTAssertEqual($0 as? Journal.Problem, .unknownEntry)
        }
        XCTAssertThrowsError(try journal.askInTheMorning(about: UUID(), today: thursday))
    }

    func testAskedInTheMorningFromFiveTheDayAfter() throws {
        let drink = wine(on: wednesday)
        var journal = try makeJournal(with: drink)
        try journal.askInTheMorning(about: drink.id, today: wednesday)
        XCTAssertEqual(journal.morningQuestions(today: wednesday, hour: 23), [], "not the same evening")
        XCTAssertEqual(journal.morningQuestions(today: thursday, hour: 1), [], "not in the small hours")
        XCTAssertEqual(journal.morningQuestions(today: thursday, hour: 7).map(\.id), [drink.id])
        XCTAssertEqual(journal.morningQuestions(today: thursday.adding(days: 1), hour: 1).map(\.id), [drink.id])
        XCTAssertEqual(journal.morningQuestions(today: wednesday.adding(days: 4), hour: 9), [], "lapses quietly after three days")
        XCTAssertFalse(journal.tookMindfulMoment(on: wednesday), "waiting isn't answering")
    }

    func testAnsweringInTheMorningCountsThatMorning() throws {
        let drink = wine(on: wednesday)
        var journal = try makeJournal(with: drink)
        try journal.askInTheMorning(about: drink.id, today: wednesday)
        try journal.noteEnjoyment(of: drink.id, answer: "Catching up with Mum", at: evening, today: thursday)
        XCTAssertEqual(journal.morningQuestions(today: thursday, hour: 9), [])
        XCTAssertTrue(journal.tookMindfulMoment(on: thursday))
        try journal.askInTheMorning(about: drink.id, today: thursday)
        XCTAssertEqual(journal.note(for: drink.id)?.answer, "Catching up with Mum", "an answer is kept")
    }

    func testLettingGoOfAQuestion() throws {
        let drink = wine(on: wednesday)
        var journal = try makeJournal(with: drink)
        try journal.askInTheMorning(about: drink.id, today: wednesday)
        journal.letGo(ofQuestionAbout: drink.id)
        XCTAssertNil(journal.note(for: drink.id))
        XCTAssertEqual(journal.morningQuestions(today: thursday, hour: 9), [])
    }

    func testNotesGoWithTheirDrinkAndAreSaved() throws {
        let kept = wine(on: wednesday)
        let removed = wine(on: thursday)
        var journal = try makeJournal(with: kept, removed)
        try journal.noteEnjoyment(of: kept.id, answer: "Cosy", at: evening, today: wednesday)
        try journal.askInTheMorning(about: removed.id, today: thursday)
        let decoded = try JSONDecoder().decode(Journal.self, from: JSONEncoder().encode(journal))
        XCTAssertEqual(decoded, journal)
        try journal.removeEntry(id: removed.id, ifDayEmpties: .clear)
        XCTAssertNil(journal.note(for: removed.id))
        journal.clearDay(wednesday)
        XCTAssertTrue(journal.drinkNotes.isEmpty)
    }

    func testRetiredPromptStillReadsOldAnswers() {
        XCTAssertNotNil(ReflectionPrompts.prompt(id: "could-skip"))
        XCTAssertFalse(ReflectionPrompts.afterDrinks.contains { $0.id == "could-skip" }, "no longer asked")
    }
}
