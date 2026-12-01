import XCTest
import TippyModeration
@testable import TippyRewards

/// String lights' modes: on, off or at dusk; colours; effect (spec 02 addendum).
final class LightSettingsTests: XCTestCase {
    let noon = Date(timeIntervalSince1970: 1_763_553_600)
    let day = LocalDate("2026-11-19")!

    func ledgerWithLights() throws -> RewardsLedger {
        var ledger = RewardsLedger(awards: [Award(key: .pouch("demo"), coins: 200, earnedOn: day)!])
        try ledger.buy("string-lights", at: noon)
        return ledger
    }

    func testNewLightsShineTheStandardWay() throws {
        let ledger = try ledgerWithLights()
        XCTAssertEqual(ledger.lights(for: "string-lights"), LightSettings(power: .on, colors: .rainbow, effect: .twinkle))
    }

    func testChangingTheModes() throws {
        var ledger = try ledgerWithLights()
        let cozy = LightSettings(power: .atDusk, colors: .warmWhite, effect: .glow)
        try ledger.setLights(cozy, for: "string-lights")
        XCTAssertEqual(ledger.lights(for: "string-lights"), cozy)
        XCTAssertTrue(cozy.isLit(atDusk: true))
        XCTAssertFalse(cozy.isLit(atDusk: false), "at dusk only")
        XCTAssertFalse(LightSettings(power: .off).isLit(atDusk: true))
    }

    func testOnlyOwnedStrandsHaveSettings() throws {
        var ledger = try ledgerWithLights()
        XCTAssertThrowsError(try ledger.setLights(.standard, for: "lantern")) {
            XCTAssertEqual($0 as? RewardsLedger.Problem, .notLights)
        }
        XCTAssertThrowsError(try ledger.setLights(.standard, for: "nope")) {
            XCTAssertEqual($0 as? RewardsLedger.Problem, .unknownItem)
        }
        var empty = RewardsLedger()
        XCTAssertThrowsError(try empty.setLights(.standard, for: "string-lights")) {
            XCTAssertEqual($0 as? RewardsLedger.Problem, .notOwned)
        }
        // Loading drops settings for a strand she doesn't own.
        XCTAssertTrue(RewardsLedger(lightSettings: ["string-lights": .standard]).lightSettings.isEmpty)
    }

    func testSettingsAreSaved() throws {
        var ledger = try ledgerWithLights()
        try ledger.setLights(LightSettings(power: .off, colors: .holiday, effect: .chasing), for: "string-lights")
        let decoded = try RewardsCodec.decode(RewardsCodec.encode(ledger))
        XCTAssertEqual(decoded, ledger)
        XCTAssertEqual(decoded.lights(for: "string-lights").colors, .holiday)
    }

    func testAnUnknownModeFallsBackToTheDefault() throws {
        let json = #"{"power": "disco", "colors": "ocean"}"#
        let settings = try JSONDecoder().decode(LightSettings.self, from: Data(json.utf8))
        XCTAssertEqual(settings, LightSettings(power: .on, colors: .ocean, effect: .twinkle))
    }
}
