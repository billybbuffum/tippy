import XCTest
import TippyModeration
@testable import TippyRewards

final class CampTests: XCTestCase {
    let day = LocalDate("2026-11-19")!
    let noon = Date(timeIntervalSince1970: 1_763_553_600)

    /// A ledger worth `coins`, from synthetic pouches of 10.
    func ledger(coins: Int) -> RewardsLedger {
        let awards = (0..<(coins / 10)).map { Award(key: .pouch("test-\($0)"), coins: 10, earnedOn: day)! }
        return RewardsLedger(awards: awards)
    }

    // MARK: Catalog

    func testCatalogIsConsistent() {
        let ids = CampCatalog.items.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count, "item IDs are unique")
        XCTAssertEqual(CampCatalog.routes.map(\.id), ["strand-pond", "strand-back"])
        XCTAssertEqual(CampCatalog.items.count, 19)
        XCTAssertEqual(CampCatalog.shopItems.count, 14, "the firefly jar and the four side-path finds are find-only")
        XCTAssertEqual(CampCatalog.shopCards.count, 12, "the three willows share one card")
        XCTAssertEqual(CampCatalog.shopItems.filter { $0.price <= 12 }.count, 3, "three starters")
        for item in CampCatalog.items {
            let somewhere = item.kind == .strand ? !CampCatalog.routes.isEmpty
                : CampGeometry.suggestedPoint(for: item.kind, footprint: .of(item.id), avoiding: []) != nil
            XCTAssertTrue(somewhere, "\(item.id) has somewhere to go")
            XCTAssertEqual(item.inShop, item.price > 0, "\(item.id): shop items have a price, finds don't")
        }
        XCTAssertFalse(CampCatalog.item("firefly-jar")!.inShop)
    }

    // MARK: Buying

    func testBuyingSpendsCoinsAndOwnsTheItem() throws {
        var ledger = ledger(coins: 30)
        try ledger.buy("lantern", at: noon)
        XCTAssertEqual(ledger.spent, 10)
        XCTAssertEqual(ledger.balance, 20)
        XCTAssertTrue(ledger.owns("lantern"))
        XCTAssertEqual(ledger.storedItems(), ["lantern"])
    }

    func testBuyingWithTheExactBalance() throws {
        var ledger = ledger(coins: 10)
        try ledger.buy("lantern", at: noon)
        XCTAssertEqual(ledger.balance, 0)
    }

    func testBuyingIsRefusedForEveryReason() throws {
        var ledger = ledger(coins: 20)
        XCTAssertThrowsError(try ledger.buy("nope", at: noon)) { XCTAssertEqual($0 as? RewardsLedger.Problem, .unknownItem) }
        XCTAssertThrowsError(try ledger.buy("firefly-jar", at: noon)) { XCTAssertEqual($0 as? RewardsLedger.Problem, .notForSale) }
        XCTAssertThrowsError(try ledger.buy("willow-arch", at: noon)) { XCTAssertEqual($0 as? RewardsLedger.Problem, .insufficientCoins) }
        try ledger.buy("lantern", at: noon)
        XCTAssertThrowsError(try ledger.buy("lantern", at: noon)) { XCTAssertEqual($0 as? RewardsLedger.Problem, .alreadyOwned) }
        XCTAssertEqual(ledger.purchases.count, 1, "a refused purchase records nothing")
        XCTAssertEqual(ledger.balance, 10)
    }

    // MARK: Grants

    func testGrantsAreFreeAndOncePerKey() {
        var ledger = RewardsLedger()
        XCTAssertTrue(ledger.grant("firefly-jar", key: .find("willow-lantern")))
        XCTAssertFalse(ledger.grant("firefly-jar", key: .find("willow-lantern")))
        XCTAssertFalse(ledger.grant("not-an-item", key: .find("elsewhere")))
        XCTAssertTrue(ledger.owns("firefly-jar"))
        XCTAssertEqual(ledger.balance, 0)
        XCTAssertEqual(ledger.grants.count, 1)
    }

    func testGrantingAnOwnedItemIsHarmless() throws {
        var ledger = ledger(coins: 20)
        try ledger.buy("seashell", at: noon)
        XCTAssertTrue(ledger.grant("seashell", key: .find("shore-shell")))
        XCTAssertEqual(ledger.storedItems(), ["seashell"], "still one seashell")
    }

    // MARK: Placing (spec 09: free placement)

    func point(_ x: Int, _ y: Int) -> CampSpot { .point(CampPoint(x: x, y: y)) }

    func testPlacingMovingAndStoring() throws {
        var ledger = ledger(coins: 60)
        try ledger.buy("sprout", at: noon)
        try ledger.buy("seashell", at: noon)
        XCTAssertEqual(try ledger.place("sprout", at: point(14, 80)), point(14, 80), "an open spot on the grass")
        XCTAssertEqual(ledger.spot(of: "sprout"), point(14, 80))

        // Moving: just place it again.
        try ledger.place("sprout", at: point(110, 30))
        XCTAssertEqual(ledger.spot(of: "sprout"), point(110, 30))

        // Two can stand near each other; nothing is swapped out.
        try ledger.place("seashell", at: point(104, 30))
        XCTAssertEqual(ledger.storedItems(), [])

        ledger.store("sprout")
        XCTAssertEqual(ledger.storedItems(), ["sprout"])
        XCTAssertNil(ledger.spot(of: "sprout"))
        XCTAssertEqual(ledger.balance, 60 - 24, "moving and storing are free")
    }

    func testPointsAreNudgedToWhereTheirKindMayGo() throws {
        var ledger = ledger(coins: 60)
        try ledger.buy("sprout", at: noon)
        try ledger.buy("lily-planter", at: noon)
        // A ground item dropped in the pond lands on its shore.
        guard case .point(let shore) = try ledger.place("sprout", at: point(64, 54)) else { return XCTFail("not a point") }
        XCTAssertTrue(CampGeometry.allows(.ground, at: shore))
        XCTAssertTrue(CampGeometry.standsOnDryGround(shore), "its feet are on the bank, not in the water")
        // Dropped on the pet, it moves out of the pet's way.
        guard case .point(let clear) = try ledger.place("sprout", at: point(64, 90)) else { return XCTFail("not a point") }
        XCTAssertFalse(CampGeometry.inKeepClear(clear))
        // A water item dropped on the grass floats on the pond.
        guard case .point(let afloat) = try ledger.place("lily-planter", at: point(10, 40)) else { return XCTFail("not a point") }
        XCTAssertTrue(CampGeometry.inPond(afloat, margin: 0.8))
        // Outside the camp's edges it comes back in.
        guard case .point(let inside) = try ledger.place("sprout", at: point(0, 128)) else { return XCTFail("not a point") }
        XCTAssertTrue(CampGeometry.allows(.ground, at: inside))
    }

    /// The rules judge what's drawn: a sprout whose middle is on the grass
    /// just above the pond stands with its feet in the water, so it steps up
    /// onto the bank.
    func testAPlantStandsOnTheBankNotWithItsFeetInTheWater() throws {
        let edge = CampPoint(x: 40, y: 30)
        XCTAssertFalse(CampGeometry.inPond(edge, margin: 1.15), "its middle is on the grass")
        XCTAssertFalse(CampGeometry.standsOnDryGround(edge), "but its feet, 13 pixels lower, are in the water")
        XCTAssertFalse(CampGeometry.allows(.ground, at: edge))
        var ledger = ledger(coins: 60)
        try ledger.buy("sprout", at: noon)
        guard case .point(let placed) = try ledger.place("sprout", at: .point(edge)) else { return XCTFail("not a point") }
        XCTAssertTrue(CampGeometry.standsOnDryGround(placed))
        XCTAssertLessThan(placed.y, edge.y, "it steps back onto the far bank")
        // Lights stand on the ground too.
        XCTAssertFalse(CampGeometry.allows(.light, at: edge))
    }

    /// A willow is bigger, and stands on a mound further below its middle: it
    /// needs more of the bank than a sprout does.
    func testAWillowStandsOnTheBank() throws {
        let behindThePond = CampPoint(x: 34, y: 30)
        XCTAssertTrue(CampGeometry.allows(.ground, at: CampPoint(x: 34, y: 14)), "a sprout fits here")
        XCTAssertFalse(CampGeometry.allows(.ground, at: behindThePond, footprint: .willow), "its mound would be in the water")
        XCTAssertTrue(CampGeometry.allows(.ground, at: CampPoint(x: 34, y: 20), footprint: .willow), "on the far bank")
        XCTAssertEqual(Footprint.of("willow-2"), .willow)
        XCTAssertEqual(Footprint.of("sprout"), .decoration)
        var ledger = ledger(coins: 150)
        try ledger.buy("willow-arch", at: noon)
        guard case .point(let placed) = try ledger.place("willow-arch", at: .point(behindThePond)) else { return XCTFail("not a point") }
        XCTAssertTrue(CampGeometry.standsOnDryGround(placed, footprint: .willow))
        guard case .point(let suggested) = try ledger.placeSuggested("willow-arch") else { return XCTFail("not a point") }
        XCTAssertTrue(CampGeometry.allows(.ground, at: suggested, footprint: .willow))
    }

    /// Everything drawn stays on screen: nothing stands in the bottom band the
    /// signpost covers on small phones, or is cut off at the sides.
    func testNothingIsDrawnPastTheEdges() throws {
        XCTAssertFalse(CampGeometry.allows(.ground, at: CampPoint(x: 14, y: 112)), "its feet would be under the signpost")
        XCTAssertTrue(CampGeometry.allows(.ground, at: CampPoint(x: 14, y: 107)))
        XCTAssertFalse(CampGeometry.allows(.ground, at: CampPoint(x: 10, y: 80)), "cut off at the left")
        XCTAssertFalse(CampGeometry.allows(.ground, at: CampPoint(x: 120, y: 80)), "cut off at the right")
        XCTAssertFalse(CampGeometry.allows(.light, at: CampPoint(x: 18, y: 10)), "its top would be under the HUD")
        var ledger = ledger(coins: 60)
        try ledger.buy("mushroom", at: noon)
        guard case .point(let placed) = try ledger.place("mushroom", at: .point(CampPoint(x: 20, y: 124))) else { return XCTFail("not a point") }
        XCTAssertTrue(CampGeometry.isDrawnOnScreen(placed))
        XCTAssertLessThanOrEqual(placed.y + Footprint.decoration.base, 120)
    }

    func testNudgingIsDeterministic() {
        let a = CampGeometry.nearestAllowed(.ground, to: CampPoint(x: 64, y: 90))
        let b = CampGeometry.nearestAllowed(.ground, to: CampPoint(x: 64, y: 90))
        XCTAssertEqual(a, b)
        XCTAssertNotNil(a)
        XCTAssertNil(CampGeometry.nearestAllowed(.strand, to: CampPoint(x: 10, y: 10)), "strands hang on routes")
    }

    func testASuggestedSpotIsOpenAndAllowed() throws {
        var ledger = ledger(coins: 100)
        try ledger.buy("sprout", at: noon)
        try ledger.buy("seashell", at: noon)
        guard case .point(let first) = try ledger.placeSuggested("sprout"),
              case .point(let second) = try ledger.placeSuggested("seashell") else { return XCTFail("not points") }
        XCTAssertTrue(CampGeometry.allows(.ground, at: first))
        XCTAssertTrue(CampGeometry.allows(.ground, at: second))
        XCTAssertNotEqual(first, second, "the second goes somewhere free")
    }

    func testAtMostTwelveAreOut() throws {
        var ledger = ledger(coins: 0)
        let items = CampCatalog.items.filter { $0.kind != .strand }.map(\.id)
        for (index, id) in items.enumerated() { ledger.grant(id, key: .find("test-\(index)")) }
        XCTAssertGreaterThan(items.count, CampGeometry.maxOut)
        for id in items.prefix(CampGeometry.maxOut) { try ledger.placeSuggested(id) }
        XCTAssertEqual(ledger.placements.count, 12)
        XCTAssertThrowsError(try ledger.placeSuggested(items[CampGeometry.maxOut])) {
            XCTAssertEqual($0 as? RewardsLedger.Problem, .campFull)
        }
        // One that's out can still move.
        XCTAssertNoThrow(try ledger.place(items[0], at: point(20, 30)))
        ledger.store(items[0])
        XCTAssertNoThrow(try ledger.placeSuggested(items[CampGeometry.maxOut]), "room again")
    }

    func testPlacingIsRefusedForEveryReason() throws {
        var ledger = ledger(coins: 20)
        try ledger.buy("lantern", at: noon)
        XCTAssertThrowsError(try ledger.place("lantern", at: .route("roof"))) { XCTAssertEqual($0 as? RewardsLedger.Problem, .unknownSlot) }
        XCTAssertThrowsError(try ledger.place("nope", at: point(10, 10))) { XCTAssertEqual($0 as? RewardsLedger.Problem, .unknownItem) }
        XCTAssertThrowsError(try ledger.place("sprout", at: point(10, 30))) { XCTAssertEqual($0 as? RewardsLedger.Problem, .notOwned) }
        XCTAssertThrowsError(try ledger.place("lantern", at: .route("strand-pond"))) { XCTAssertEqual($0 as? RewardsLedger.Problem, .wrongSlotKind) }
        XCTAssertTrue(ledger.placements.isEmpty)
    }

    // MARK: Persistence

    func testCodecRoundTripWithCamp() throws {
        var ledger = ledger(coins: 60)
        try ledger.buy("lantern", at: noon)
        ledger.grant("firefly-jar", key: .find("willow-lantern"))
        try ledger.place("lantern", at: point(18, 23))
        try ledger.place("firefly-jar", at: point(110, 23))
        let decoded = try RewardsCodec.decode(RewardsCodec.encode(ledger))
        XCTAssertEqual(decoded, ledger)
        XCTAssertEqual(decoded.spot(of: "firefly-jar"), point(110, 23))
    }

    func testDecodesAFileFromBeforeTheCamp() throws {
        let json = #"{"version": 1, "awards": [{"key": "checkIn:2026-11-19", "coins": 5, "earnedOn": "2026-11-19"}], "recaps": []}"#
        let ledger = try RewardsCodec.decode(Data(json.utf8))
        XCTAssertEqual(ledger.balance, 5)
        XCTAssertTrue(ledger.purchases.isEmpty)
        XCTAssertTrue(ledger.placements.isEmpty)
        XCTAssertTrue(ledger.owned.isEmpty)
    }

    func testFixedSpotsFromVersionOneKeepTheirPlace() throws {
        let json = #"""
        {"version": 1,
         "awards": [{"key": "pouch:demo", "coins": 100, "earnedOn": "2026-11-19"}],
         "purchases": [{"itemID": "lantern", "price": 10, "at": "2026-11-19T18:00:00Z"},
                       {"itemID": "sprout", "price": 12, "at": "2026-11-19T18:00:00Z"},
                       {"itemID": "lily-planter", "price": 35, "at": "2026-11-19T18:00:00Z"}],
         "placements": [{"slotID": "light-1", "itemID": "lantern"},
                        {"slotID": "ground-1", "itemID": "sprout"},
                        {"slotID": "water-1", "itemID": "lily-planter"},
                        {"slotID": "attic", "itemID": "seashell"}]}
        """#
        let ledger = try RewardsCodec.decode(Data(json.utf8))
        XCTAssertEqual(ledger.spot(of: "lantern"), point(18, 23), "where light-1 was")
        XCTAssertEqual(ledger.spot(of: "sprout"), point(14, 79), "where ground-1 was, a pixel in so its leaves aren't cut off at the edge")
        XCTAssertEqual(ledger.spot(of: "lily-planter"), point(49, 51), "where water-1 was")
        XCTAssertNil(ledger.spot(of: "seashell"), "an unknown spot (and an item not owned) is dropped")
        XCTAssertEqual(ledger.placements.count, 3)
    }

    func testLoadingRepairsPlacements() {
        let purchases = [Purchase(itemID: "lantern", price: 10, at: noon), Purchase(itemID: "sprout", price: 12, at: noon)]
        let ledger = RewardsLedger(
            awards: [Award(key: .pouch("a"), coins: 50, earnedOn: day)!],
            purchases: purchases,
            placements: [
                "lantern": point(18, 23),            // fine
                "sprout": point(40, 30),             // feet in the pond: nudged onto the bank
                "mushroom": point(10, 30),           // not owned: dropped
            ]
        )
        XCTAssertEqual(ledger.spot(of: "lantern"), point(18, 23))
        guard case .point(let sprout) = ledger.spot(of: "sprout") else { return XCTFail("the sprout was dropped") }
        XCTAssertTrue(CampGeometry.allows(.ground, at: sprout))
        XCTAssertNotEqual(sprout, CampPoint(x: 40, y: 30), "a camp saved under the old rules is fixed when it loads")
        XCTAssertNil(ledger.spot(of: "mushroom"))
        XCTAssertEqual(ledger.balance, 28, "purchases stay as history")
    }

    // MARK: String lights

    func testStringLightsHangOnAStrandRoute() throws {
        var ledger = ledger(coins: 200)
        try ledger.buy("string-lights", at: noon)
        XCTAssertThrowsError(try ledger.place("string-lights", at: point(110, 23))) {
            XCTAssertEqual($0 as? RewardsLedger.Problem, .wrongSlotKind, "not in a corner")
        }
        try ledger.place("string-lights", at: .route("strand-pond"))
        XCTAssertEqual(ledger.item(onRoute: "strand-pond"), "string-lights")
        try ledger.place("string-lights", at: .route("strand-back"))
        XCTAssertNil(ledger.item(onRoute: "strand-pond"))
        XCTAssertEqual(ledger.item(onRoute: "strand-back"), "string-lights")
        XCTAssertThrowsError(try ledger.placeSuggested("string-lights"), "she picks a route herself")
    }

    func testStringLightsSavedInACornerGoBackToStorage() throws {
        let json = #"""
        {"version": 1, "awards": [{"key": "pouch:demo", "coins": 200, "earnedOn": "2026-11-19"}],
         "purchases": [{"itemID": "string-lights", "price": 90, "at": "2026-11-19T18:00:00Z"}],
         "placements": [{"slotID": "light-2", "itemID": "string-lights"}]}
        """#
        let ledger = try RewardsCodec.decode(Data(json.utf8))
        XCTAssertNil(ledger.spot(of: "string-lights"))
        XCTAssertEqual(ledger.storedItems(), ["string-lights"], "kept, ready to hang")
    }
}
