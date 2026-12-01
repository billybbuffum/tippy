import XCTest

/// The camp: the shop and decorating (spec 02). One scenario per method; see SmokeSupport.swift.
final class CampScenarios: SmokeScenario {
    /// Open the shop from the coin badge, buy the lantern, place it straight away.
    func testBuyAndPlace() {
        launch(seed: .coins)
        screen("home", element("camp-scene"))
        XCTAssertEqual(element("coin-balance-label").label, "120 coins")
        element("coin-badge-button").tap()
        screen("shop", element("shop-sheet"))
        element("buy-lantern-button").tap()
        tapDialogButton("confirm-buy-button", title: "Buy it")
        screen("bought", element("bought-label"))
        XCTAssertEqual(element("shop-balance-label").label, "110 coins")
        element("place-now-button").tap()
        screen("choose-spot", element("camp-slot-light-1"))
        element("camp-slot-light-1").tap()
        pause()
        element("decorate-done-button").tap()
        screen("placed", element("camp-item-lantern"))
        XCTAssertEqual(element("coin-balance-label").label, "110 coins")
    }

    /// String lights hang on a route, not in a corner: buy them, string them
    /// across the pond, then move them along the back of the camp.
    func testStringLights() {
        launch(seed: .coins)
        screen("home", element("camp-scene"))
        element("coin-badge-button").tap()
        screen("shop", element("shop-sheet"))
        reveal(element("buy-string-lights-button"))
        element("buy-string-lights-button").tap()
        tapDialogButton("confirm-buy-button", title: "Buy it")
        screen("bought", element("bought-label"))
        XCTAssertTrue(element("bought-label").label.hasSuffix("are yours!"), element("bought-label").label)
        element("place-now-button").tap()
        screen("pick-a-route", element("camp-slot-strand-pond"))
        XCTAssertFalse(element("camp-slot-light-1").isEnabled, "not in a corner")
        element("camp-slot-strand-pond").tap()
        pause()
        element("decorate-done-button").tap()
        screen("across-the-pond", element("camp-item-string-lights"))
        element("decorate-button").tap()
        screen("decorating", element("camp-slot-strand-pond"))
        element("camp-slot-strand-pond").tap()
        screen("lights-spot", element("move-item-button"))
        element("move-item-button").tap()
        screen("pick-again", element("camp-slot-strand-back"))
        element("camp-slot-strand-back").tap()
        pause()
        element("decorate-done-button").tap()
        screen("along-the-back", element("camp-item-string-lights"))
    }

    /// The showpiece is out of reach with 120 coins; the starters aren't.
    func testShopNotEnough() {
        launch(seed: .coins)
        screen("home", element("camp-scene"))
        element("coin-badge-button").tap()
        screen("shop", element("shop-sheet"))
        XCTAssertTrue(element("buy-lantern-button").isEnabled)
        reveal(element("buy-willow-arch-button"))
        screen("showpiece", element("buy-willow-arch-button"))
        XCTAssertFalse(element("buy-willow-arch-button").isEnabled, "150 coins is more than 120")
        element("shop-done-button").tap()
        screen("home-again", element("camp-scene"))
    }

    /// Decorate: move the sprout, put the seashell away, place the mushroom from storage.
    func testDecorateMoveStore() {
        launch(seed: .furnishedCamp)
        screen("camp", element("camp-item-sprout"))
        element("decorate-button").tap()
        screen("decorating", element("camp-slot-ground-1"))

        element("camp-slot-ground-1").tap()
        screen("sprout-spot", element("move-item-button"))
        element("move-item-button").tap()
        screen("choose-new-spot", element("decorate-hint-label"))
        element("camp-slot-ground-5").tap()
        pause()

        element("camp-slot-ground-4").tap()
        screen("seashell-spot", element("store-item-button"))
        element("store-item-button").tap()
        pause()

        element("camp-slot-ground-2").tap()
        screen("empty-spot", element("place-mushroom-button"))
        element("place-mushroom-button").tap()
        pause()

        element("decorate-done-button").tap()
        screen("rearranged", element("camp-item-mushroom"))
        XCTAssertTrue(element("camp-item-sprout").exists)
        XCTAssertFalse(element("camp-item-seashell").exists, "the seashell is in storage")
        XCTAssertEqual(element("coin-balance-label").label, "60 coins", "moving and storing are free")
    }
}
