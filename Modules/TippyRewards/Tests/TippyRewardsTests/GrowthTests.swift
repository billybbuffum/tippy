import XCTest
import TippyModeration
@testable import TippyRewards

/// The willow grows from a seed as she waters it, once a day (spec 10).
final class GrowthTests: XCTestCase {
    let first = LocalDate("2026-12-02")!
    let noon = Date(timeIntervalSince1970: 1_764_676_800)

    func plantedWillow() throws -> RewardsLedger {
        var ledger = RewardsLedger(awards: [Award(key: .pouch("demo"), coins: 200, earnedOn: first)!])
        try ledger.buy("willow-arch", at: noon)
        try ledger.placeSuggested("willow-arch")
        return ledger
    }

    func testStagesAndThresholds() {
        XCTAssertEqual(GrowthStage.after(0), .seed)
        XCTAssertEqual(GrowthStage.after(1), .seed)
        XCTAssertEqual(GrowthStage.after(2), .sprout)
        XCTAssertEqual(GrowthStage.after(5), .sapling)
        XCTAssertEqual(GrowthStage.after(8), .young)
        XCTAssertEqual(GrowthStage.after(12), .full)
        XCTAssertEqual(GrowthStage.after(40), .full)
        XCTAssertEqual(PlantGrowth(waterings: 6).wateringsToNextStage, 2)
        XCTAssertNil(PlantGrowth.grown.wateringsToNextStage)
    }

    func testANewWillowIsASeedThatGrowsWithDailyWater() throws {
        var ledger = try plantedWillow()
        XCTAssertEqual(ledger.growth(of: "willow-arch").stage, .seed)
        XCTAssertTrue(ledger.growth(of: "willow-arch").isThirsty(on: first))
        XCTAssertEqual(try ledger.water("willow-arch", on: first), .seed)
        XCTAssertFalse(ledger.growth(of: "willow-arch").isThirsty(on: first), "watered today")
        XCTAssertThrowsError(try ledger.water("willow-arch", on: first)) {
            XCTAssertEqual($0 as? RewardsLedger.Problem, .alreadyWatered, "once a day")
        }
        // Twelve days of water, with a gap that only pauses it.
        var day = first
        for _ in 1..<GrowthStage.full.waterings {
            day = day.adding(days: 2)
            try ledger.water("willow-arch", on: day)
        }
        XCTAssertEqual(ledger.growth(of: "willow-arch").stage, .full)
        XCTAssertFalse(ledger.growth(of: "willow-arch").isThirsty(on: day.adding(days: 1)), "full grown needs no more")
        XCTAssertThrowsError(try ledger.water("willow-arch", on: day.adding(days: 1))) {
            XCTAssertEqual($0 as? RewardsLedger.Problem, .fullyGrown)
        }
    }

    func testOnlyAPlacedOwnedWillowTakesWater() throws {
        var ledger = try plantedWillow()
        XCTAssertThrowsError(try ledger.water("lantern", on: first)) { XCTAssertEqual($0 as? RewardsLedger.Problem, .doesNotGrow) }
        XCTAssertThrowsError(try ledger.water("nope", on: first)) { XCTAssertEqual($0 as? RewardsLedger.Problem, .unknownItem) }
        ledger.store("willow-arch")
        XCTAssertThrowsError(try ledger.water("willow-arch", on: first)) { XCTAssertEqual($0 as? RewardsLedger.Problem, .notPlaced) }
        var empty = RewardsLedger()
        XCTAssertThrowsError(try empty.water("willow-arch", on: first)) { XCTAssertEqual($0 as? RewardsLedger.Problem, .notOwned) }
    }

    func testGrowthIsKeptWhenPutAwayAndSaved() throws {
        var ledger = try plantedWillow()
        try ledger.water("willow-arch", on: first)
        try ledger.water("willow-arch", on: first.adding(days: 1))
        ledger.store("willow-arch")
        try ledger.placeSuggested("willow-arch")
        XCTAssertEqual(ledger.growth(of: "willow-arch").stage, .sprout, "putting it away doesn't undo growing")
        let decoded = try RewardsCodec.decode(RewardsCodec.encode(ledger))
        XCTAssertEqual(decoded, ledger)
        XCTAssertEqual(decoded.growth(of: "willow-arch").lastWatered, first.adding(days: 1))
    }

    func testAWillowBoughtBeforeGrowingIsAlreadyFullGrown() throws {
        let json = #"""
        {"version": 2, "awards": [{"key": "pouch:demo", "coins": 200, "earnedOn": "2026-11-19"}],
         "purchases": [{"itemID": "willow-arch", "price": 150, "at": "2026-11-19T18:00:00Z"}],
         "placements": [{"itemID": "willow-arch", "spot": {"x": 110, "y": 30}}]}
        """#
        let ledger = try RewardsCodec.decode(Data(json.utf8))
        XCTAssertEqual(ledger.growth(of: "willow-arch").stage, .full)
        // A file that already records growth keeps exactly that.
        let reloaded = try RewardsCodec.decode(RewardsCodec.encode(try plantedWillow()))
        XCTAssertEqual(reloaded.growth(of: "willow-arch").stage, .seed)
    }
}
