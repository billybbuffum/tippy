import XCTest

/// The camp: the shop and decorating (spec 02). One scenario per method; see SmokeSupport.swift.
final class CampScenarios: SmokeScenario {
    /// Open the shop from the coin badge, buy the lantern, and "Place it now":
    /// it's put somewhere free for her to drag where she likes (spec 09).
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
        screen("placed-for-you", element("camp-item-lantern"))
        XCTAssertTrue(element("decorate-hint-label").label.contains("Drag the paper lantern"), element("decorate-hint-label").label)
        element("decorate-done-button").tap()
        screen("placed", element("log-drink-button"))
        XCTAssertTrue(element("camp-item-lantern").exists)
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

    /// The string lights have modes: from the switch on their post, make them
    /// warm white and flashing, then switch them off.
    func testLightModes() {
        launch(seed: .litCamp)
        screen("lit-camp", element("camp-item-string-lights"))
        XCTAssertEqual(element("camp-item-string-lights").value as? String, "On, rainbow, twinkle")
        element("string-lights-switch").tap()
        screen("light-settings", element("lights-sheet"))
        element("lights-colors-warmWhite").tap()
        element("lights-effect-flashing").tap()
        pause()
        screen("warm-and-flashing", element("lights-preview"))
        XCTAssertEqual(element("lights-preview").value as? String, "On, warm white, flashing")
        element("lights-power-off").tap()
        pause()
        element("lights-done-button").tap()
        screen("lights-off", element("camp-item-string-lights"))
        XCTAssertEqual(element("camp-item-string-lights").value as? String, "Off")
    }

    /// The willow grows with daily water (spec 10): water the thirsty sprout
    /// and it becomes a sapling; it's had its water for today after that.
    func testWaterWillow() {
        launch(seed: .growingWillow)
        screen("thirsty-sprout", element("water-willow-arch-button"))
        XCTAssertTrue(element("camp-item-willow-arch").value.map { "\($0)" }?.hasPrefix("Sprout") ?? false,
                      "\(String(describing: element("camp-item-willow-arch").value))")
        element("water-willow-arch-button").tap()
        screen("grew", element("care-note"))
        XCTAssertTrue(element("care-note").label.contains("grew into a sapling"), element("care-note").label)
        XCTAssertTrue(element("water-willow-arch-button").waitForNonExistence(timeout: 5), "once a day")
        XCTAssertTrue(element("camp-item-willow-arch").value.map { "\($0)" }?.hasPrefix("Sapling") ?? false)
    }

    /// Two grown willows a little too far apart lean towards each other, the
    /// only hint (spec 10), reaching further and back; dragged closer, they arch.
    func testWillowsReach() {
        launch(seed: .willowsApart, arguments: ["-ui-smoke-pulse-willows"])
        let right = element("camp-item-willow-2")
        screen("reaching", right)
        XCTAssertTrue("\(right.value ?? "")".contains("leaning towards the willow on the left"), "\(String(describing: right.value))")
        // A few slow reaches for the recording.
        Thread.sleep(forTimeInterval: 4)
        XCTAssertFalse(element("camp-arch-willow-arch-willow-2").exists)
        element("decorate-button").tap()
        screen("decorating", element("camp-ground"))
        right.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.5, thenDragTo: element("camp-scene").coordinate(withNormalizedOffset: CGVector(dx: 0.61, dy: 0.14)))
        pause()
        element("decorate-done-button").tap()
        screen("arched", element("camp-arch-willow-arch-willow-2"))
        XCTAssertFalse("\(right.value ?? "")".contains("leaning"), "arched willows stand straight")
    }

    /// Two grown willows side by side arch together; drag one away in decorate
    /// mode and the arch parts (spec 10).
    func testWillowArch() {
        launch(seed: .willowPair)
        screen("arched", element("camp-arch-willow-arch-willow-2"))
        element("decorate-button").tap()
        screen("decorating", element("camp-ground"))
        let from = element("camp-item-willow-2").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let to = element("camp-scene").coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.62))
        from.press(forDuration: 0.5, thenDragTo: to)
        pause()
        element("decorate-done-button").tap()
        screen("apart", element("camp-item-willow-2"))
        XCTAssertFalse(element("camp-arch-willow-arch-willow-2").exists, "too far apart to arch")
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

    /// Decorations go where they look right (spec 09): the sprout dropped in
    /// the middle of the pond steps out onto the bank, feet and all, and the
    /// seashell dragged to the very bottom stays in view, above the signpost.
    func testDecorationsStayOutOfThePond() {
        launch(seed: .furnishedCamp)
        screen("camp", element("camp-item-sprout"))
        element("decorate-button").tap()
        screen("decorating", element("camp-ground"))
        let camp = element("camp-scene")
        let scene = camp.frame
        let pixel = scene.width / 128
        /// Where a decoration's art stands: 13 of its 40 pixels below its middle.
        /// One snapshot of its frame (each read walks the whole screen).
        func feet(_ item: XCUIElement) -> CGPoint {
            let frame = item.frame
            return CGPoint(x: frame.midX, y: frame.midY + frame.height * 13 / 40)
        }
        /// The pond is an ellipse centred at (64, 53.8) of the camp's 128 pixels.
        func isInThePond(_ point: CGPoint) -> Bool {
            let dx = (point.x - scene.minX - 64 * pixel) / (39.7 * pixel)
            let dy = (point.y - scene.minY - 53.8 * pixel) / (16.6 * pixel)
            return dx * dx + dy * dy < 1
        }

        let sprout = element("camp-item-sprout")
        sprout.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.5, thenDragTo: camp.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.44)))
        pause()
        screen("on-the-bank", sprout)
        let sproutFeet = feet(sprout)
        XCTAssertFalse(isInThePond(sproutFeet), "the sprout stands on the bank, not in the water: \(sproutFeet) in \(scene)")

        let seashell = element("camp-item-seashell")
        seashell.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.5, thenDragTo: camp.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.99)))
        pause()
        screen("kept-in-view", seashell)
        let shellFeet = feet(seashell)
        XCTAssertLessThanOrEqual(shellFeet.y, scene.minY + 120 * pixel + 1, "it stands above the bottom band")

        element("decorate-done-button").tap()
        let signpost = element("wander-next-label")
        screen("done", signpost)
        XCTAssertLessThanOrEqual(shellFeet.y, signpost.frame.minY, "the signpost doesn't hide it")
    }

    /// Decorate freely (spec 09): drag the sprout across the camp, put the
    /// seashell away, and tap the bare ground to place the mushroom there.
    func testDecorateMoveStore() {
        launch(seed: .furnishedCamp)
        screen("camp", element("camp-item-sprout"))
        element("decorate-button").tap()
        screen("decorating", element("camp-ground"))

        let sprout = element("camp-item-sprout")
        let before = sprout.frame
        let from = sprout.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let to = element("camp-scene").coordinate(withNormalizedOffset: CGVector(dx: 0.86, dy: 0.3))
        from.press(forDuration: 0.5, thenDragTo: to)
        pause()
        screen("sprout-dragged", sprout)
        XCTAssertGreaterThan(sprout.frame.midX, before.midX + 100, "the sprout moved across the camp")

        tapWhenSettled(element("camp-item-seashell"))
        screen("seashell-options", element("store-item-button"))
        element("store-item-button").tap()
        pause()

        element("camp-scene").coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.9)).tap()
        screen("empty-ground", element("place-mushroom-button"))
        element("place-mushroom-button").tap()
        pause()

        element("decorate-done-button").tap()
        screen("rearranged", element("camp-item-mushroom"))
        XCTAssertTrue(element("camp-item-sprout").exists)
        XCTAssertFalse(element("camp-item-seashell").exists, "the seashell is in storage")
        XCTAssertEqual(element("coin-balance-label").label, "60 coins", "moving and storing are free")
    }
}
