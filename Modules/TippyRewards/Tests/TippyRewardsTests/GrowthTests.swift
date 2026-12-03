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

    // MARK: Three willows, and arches

    func testUpToThreeWillows() throws {
        var ledger = RewardsLedger(awards: [Award(key: .pouch("demo"), coins: 600, earnedOn: first)!])
        XCTAssertEqual(CampCatalog.group(of: "willow-2"), ["willow-arch", "willow-2", "willow-3"])
        for id in CampCatalog.group(of: "willow-arch") { try ledger.buy(id, at: noon) }
        XCTAssertEqual(ledger.balance, 600 - 3 * 150, "150 each")
        XCTAssertTrue(CampCatalog.group(of: "willow-arch").allSatisfy { CampCatalog.grows($0) })
        XCTAssertThrowsError(try ledger.buy("willow-3", at: noon)) { XCTAssertEqual($0 as? RewardsLedger.Problem, .alreadyOwned) }
    }

    func grownWillows(at points: [String: CampPoint], youngOnes: Set<String> = []) -> RewardsLedger {
        let ids = Array(points.keys)
        return RewardsLedger(
            awards: [Award(key: .pouch("demo"), coins: 600, earnedOn: first)!],
            purchases: ids.map { Purchase(itemID: $0, price: 150, at: noon) },
            placements: points.mapValues { .point($0) },
            growth: Dictionary(uniqueKeysWithValues: ids.map { ($0, youngOnes.contains($0) ? PlantGrowth(waterings: 9) : .grown) })
        )
    }

    func testTwoGrownWillowsSideBySideArch() {
        // On the far bank, either side of the pond (where the seed puts them).
        let ledger = grownWillows(at: ["willow-arch": CampPoint(x: 88, y: 19), "willow-2": CampPoint(x: 34, y: 20)])
        XCTAssertEqual(ledger.willowArches, [WillowArch(left: "willow-2", right: "willow-arch")])
    }

    func testNoArchWhenFarApartOrNotGrown() {
        XCTAssertEqual(grownWillows(at: ["willow-arch": CampPoint(x: 14, y: 28), "willow-2": CampPoint(x: 110, y: 28)]).willowArches, [], "too far")
        XCTAssertEqual(grownWillows(at: ["willow-arch": CampPoint(x: 40, y: 20), "willow-2": CampPoint(x: 70, y: 110)]).willowArches, [], "not side by side")
        XCTAssertEqual(grownWillows(at: ["willow-arch": CampPoint(x: 40, y: 28), "willow-2": CampPoint(x: 41, y: 28)]).willowArches, [], "too close")
        XCTAssertEqual(
            grownWillows(at: ["willow-arch": CampPoint(x: 34, y: 20), "willow-2": CampPoint(x: 88, y: 19)], youngOnes: ["willow-2"]).willowArches,
            [], "both must be full grown"
        )
    }

    /// Grown willows a little too far apart to arch lean towards each other:
    /// the hint, never told, that closer they'd grow together.
    func testGrownWillowsTooFarToArchLeanTogether() {
        let ledger = grownWillows(at: ["willow-arch": CampPoint(x: 22, y: 24), "willow-2": CampPoint(x: 104, y: 22)])
        XCTAssertEqual(ledger.willowArches, [])
        XCTAssertEqual(ledger.willowLeans, ["willow-arch": .right, "willow-2": .left])
    }

    /// Young willows close enough lean in already; once both are grown they
    /// arch, and arched willows stand straight.
    func testYoungWillowsLeanInThenArch() {
        let young = PlantGrowth(waterings: GrowthStage.young.waterings)
        let points = ["willow-arch": CampPoint(x: 34, y: 20), "willow-2": CampPoint(x: 88, y: 19)]
        let ledger = RewardsLedger(
            awards: [Award(key: .pouch("demo"), coins: 600, earnedOn: first)!],
            purchases: points.keys.map { Purchase(itemID: $0, price: 150, at: noon) },
            placements: points.mapValues { .point($0) },
            growth: ["willow-arch": young, "willow-2": young]
        )
        XCTAssertEqual(ledger.willowArches, [])
        XCTAssertEqual(ledger.willowLeans, ["willow-arch": .right, "willow-2": .left])
        XCTAssertEqual(grownWillows(at: points).willowLeans, [:], "grown, they arch and stand straight")
    }

    /// Too small, too far, or not side by side: no lean.
    func testNoLeanWhenSmallFarOrNotSideBySide() {
        let sapling = PlantGrowth(waterings: GrowthStage.sapling.waterings)
        let points = ["willow-arch": CampPoint(x: 34, y: 20), "willow-2": CampPoint(x: 88, y: 19)]
        let small = RewardsLedger(
            awards: [Award(key: .pouch("demo"), coins: 600, earnedOn: first)!],
            purchases: points.keys.map { Purchase(itemID: $0, price: 150, at: noon) },
            placements: points.mapValues { .point($0) },
            growth: ["willow-arch": sapling, "willow-2": .grown]
        )
        XCTAssertEqual(small.willowLeans, [:], "a sapling is too small to reach, and the grown one has no one to reach for")
        XCTAssertEqual(grownWillows(at: ["willow-arch": CampPoint(x: 22, y: 24), "willow-2": CampPoint(x: 37, y: 81)]).willowLeans, [:], "not side by side")
    }

    func testThreeInARowMakeOneArchClosestFirst() {
        let ledger = grownWillows(at: [
            "willow-arch": CampPoint(x: 19, y: 26),
            "willow-2": CampPoint(x: 58, y: 18),
            "willow-3": CampPoint(x: 105, y: 24),
        ])
        XCTAssertEqual(ledger.willowArches, [WillowArch(left: "willow-2", right: "willow-3")], "each willow in one arch")
    }
}
