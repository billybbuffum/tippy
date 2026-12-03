import XCTest
import TippyModeration
@testable import TippyRewards

final class AwardPolicyTests: XCTestCase {
    /// Thursday; weeks start on Monday 16 November, last week is 9–15 November.
    let today = LocalDate("2026-11-19")!
    let noon = Date(timeIntervalSince1970: 1_763_553_600)

    var thisWeek: Week { Week(containing: today, firstWeekday: 2) }
    var lastWeek: Week { thisWeek.previous }

    func drinks(_ count: Double, on day: LocalDate) -> DrinkEntry {
        DrinkEntry(day: day, loggedAt: noon, kind: .beer, amount: 12, unit: .fluidOunce, abvPercent: 5,
                   standardDrinksOverride: count)
    }

    func keys(_ awards: [Award]) -> Set<String> { Set(awards.map(\.key.rawValue)) }

    // MARK: Days

    func testAmounts() {
        let yesterday = today.adding(days: -1)
        let journal = Journal(entries: [drinks(1, on: today)], drinkFreeDays: [yesterday])
        let awards = AwardPolicy.eligibleAwards(journal: journal, today: today)
        XCTAssertEqual(keys(awards), ["checkIn:2026-11-19", "checkIn:2026-11-18"])
        XCTAssertEqual(awards.first { $0.key == .checkIn(today) }?.coins, 5)
        XCTAssertEqual(awards.first { $0.key == .checkIn(yesterday) }?.earnedOn, yesterday)
        XCTAssertEqual(awards.reduce(0) { $0 + $1.coins }, 10)
    }

    /// Spec 12: a drink day and a drink-free day earn the same; coins never
    /// depend on how much she drank.
    func testDrinksNeverChangeTheCoins() {
        let freeDay = Journal(drinkFreeDays: [today])
        let twoDrinks = Journal(entries: [drinks(1, on: today), drinks(1, on: today)])
        func coins(_ journal: Journal) -> Int {
            AwardPolicy.eligibleAwards(journal: journal, today: today).reduce(0) { $0 + $1.coins }
        }
        XCTAssertEqual(coins(freeDay), coins(twoDrinks))
        XCTAssertFalse(keys(AwardPolicy.eligibleAwards(journal: freeDay, today: today)).contains("drinkFree:2026-11-19"))
    }

    func testBackfillWindowEdges() {
        let sevenAgo = today.adding(days: -7)
        let eightAgo = today.adding(days: -8)
        let journal = Journal(drinkFreeDays: [sevenAgo, eightAgo])
        let awards = keys(AwardPolicy.eligibleAwards(journal: journal, today: today))
        XCTAssertTrue(awards.contains("checkIn:2026-11-12"), "7 days back still earns")
        XCTAssertFalse(awards.contains("checkIn:2026-11-11"), "8 days back is outside the window")
    }

    func testAwardsAreNeverRevoked() throws {
        let day = today.adding(days: -2)
        var journal = Journal(drinkFreeDays: [day])
        var ledger = RewardsLedger()
        // A bonus from before spec 12 stays, as every award does.
        ledger.record(Award(key: .drinkFree(day), coins: 3, earnedOn: day)!)
        for award in AwardPolicy.eligibleAwards(journal: journal, today: today) { ledger.record(award) }
        XCTAssertEqual(ledger.balance, 8)

        // The drink-free day becomes a drink day: nothing changes.
        try journal.log(drinks(2, on: day), today: today)
        let recorded = AwardPolicy.eligibleAwards(journal: journal, today: today).filter { ledger.record($0) }
        XCTAssertTrue(recorded.isEmpty)
        XCTAssertEqual(ledger.balance, 8)

        // Clearing the day takes nothing back either.
        journal.clearDay(day)
        for award in AwardPolicy.eligibleAwards(journal: journal, today: today) { ledger.record(award) }
        XCTAssertEqual(ledger.balance, 8)
    }

    // MARK: Mindful moments (spec 12)

    func reflected(_ answer: String, on day: LocalDate) throws -> Journal {
        var journal = Journal(drinkFreeDays: [day])
        try journal.reflect(on: day, prompt: ReflectionPrompts.prompt(for: day, hadDrinks: false), answer: answer, at: noon, today: today)
        return journal
    }

    func testAMindfulMomentEarnsMoreForLongerAnswers() throws {
        func mindfulCoins(_ answer: String) throws -> Int {
            try AwardPolicy.eligibleAwards(journal: reflected(answer, on: today), today: today)
                .filter(\.key.isMindful).reduce(0) { $0 + $1.coins }
        }
        XCTAssertEqual(try mindfulCoins("Tea"), 3)
        XCTAssertEqual(try mindfulCoins(String(repeating: "a", count: 39)), 3)
        XCTAssertEqual(try mindfulCoins(String(repeating: "a", count: 40)), 5)
        XCTAssertEqual(try mindfulCoins(String(repeating: "a", count: 120)), 8)
        XCTAssertEqual(AwardKey.mindfulLonger(today).rawValue, "mindfulLonger:2026-11-19")
    }

    func testDrinkNotesCountOncePerDay() throws {
        let first = drinks(1, on: today)
        let second = drinks(1, on: today)
        var journal = Journal(entries: [first, second])
        try journal.noteEnjoyment(of: first.id, answer: "The company", at: noon, today: today)
        try journal.noteEnjoyment(of: second.id, answer: "A long, slow dinner with old friends we hadn't seen in ages", at: noon, today: today)
        let awards = AwardPolicy.eligibleAwards(journal: journal, today: today)
        XCTAssertEqual(keys(awards), ["checkIn:2026-11-19", "mindful:2026-11-19", "mindfulLonger:2026-11-19"],
                       "one moment a day, at its longest answer: more drinks never mean more coins")
    }

    func testALongerAnswerLaterTheSameDayTopsUp() throws {
        var journal = try reflected("Tea", on: today)
        var ledger = RewardsLedger()
        for award in AwardPolicy.eligibleAwards(journal: journal, today: today) { ledger.record(award) }
        XCTAssertEqual(ledger.balance, 8)
        try journal.reflect(on: today, prompt: ReflectionPrompts.prompt(for: today, hadDrinks: false),
                            answer: "Tea on the porch, then a long call with my sister", at: noon, today: today)
        for award in AwardPolicy.eligibleAwards(journal: journal, today: today) { ledger.record(award) }
        XCTAssertEqual(ledger.balance, 10)
        XCTAssertEqual(ledger.mindfulCoins(in: thisWeek), 5)
    }

    func testSyncingTwiceChangesNothing() {
        let journal = Journal(entries: [drinks(1, on: today)], drinkFreeDays: Set(lastWeek.days))
        var ledger = RewardsLedger()
        let first = AwardPolicy.eligibleAwards(journal: journal, today: today).filter { ledger.record($0) }
        let balance = ledger.balance
        let second = AwardPolicy.eligibleAwards(journal: journal, today: today).filter { ledger.record($0) }
        XCTAssertFalse(first.isEmpty)
        XCTAssertTrue(second.isEmpty)
        XCTAssertEqual(ledger.balance, balance)
    }

    func testChangingWeekStartDoesNotShowTheSameRecapTwice() throws {
        for firstWeekday in [1, 2] {
            var settings = ModerationSettings()
            settings.firstWeekday = firstWeekday
            let days = Set((9...13).map { LocalDate(year: 2026, month: 11, day: $0)! })
            var journal = Journal(settings: settings, drinkFreeDays: days)
            var ledger = RewardsLedger()
            for award in AwardPolicy.eligibleAwards(journal: journal, today: today) { ledger.record(award) }
            let originalBalance = ledger.balance
            let originalWeek = journal.week(containing: today).previous
            ledger.markRecapSeen(originalWeek, at: noon, nextWeekIdea: "Tea")

            // Repeatedly switching in both directions cannot farm coins or recaps,
            // even across a save/reload. Daily rewards use their exact day.
            for weekday in [1, 2, 1, 2] {
                let previousIdea = ledger.recap(for: originalWeek)?.nextWeekIdea
                journal.settings.firstWeekday = weekday
                ledger = try RewardsCodec.decode(RewardsCodec.encode(ledger))
                for award in AwardPolicy.eligibleAwards(journal: journal, today: today) { ledger.record(award) }
                let week = journal.week(containing: today).previous
                XCTAssertEqual(ledger.balance, originalBalance)
                XCTAssertNil(RecapPolicy.weekToRecap(journal: journal, ledger: ledger, today: today))
                XCTAssertEqual(ledger.recap(for: week)?.nextWeekIdea, previousIdea)
                ledger.markRecapSeen(week, at: noon, nextWeekIdea: "A walk")
                XCTAssertEqual(ledger.recaps.count, 1)
            }
        }
    }
}
